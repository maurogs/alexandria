require "net/http"
require "json"

# Thin client for DeepSeek's OpenAI-compatible chat completions API.
class DeepSeekClient
  BASE_URL = ENV.fetch("DEEPSEEK_BASE_URL", "https://api.deepseek.com").freeze
  DEFAULT_MODEL = "deepseek-chat".freeze

  class Error < StandardError
    attr_reader :status

    def initialize(message, status: nil)
      super(message)
      @status = status
    end
  end

  Response = Struct.new(:content, :tokens, :model, keyword_init: true)

  def initialize(api_key: nil, model: nil)
    @api_key = api_key.presence || ENV["DEEPSEEK_API_KEY"].presence
    @model = model.presence || DEFAULT_MODEL
  end

  def configured?
    @api_key.present?
  end

  def chat(messages, temperature: 0.3, json: false, max_tokens: 1_800)
    raise Error, "Falta la API key de DeepSeek" if @api_key.blank?

    uri = URI("#{BASE_URL}/chat/completions")
    request = Net::HTTP::Post.new(uri)
    request["Authorization"] = "Bearer #{@api_key}"
    request["Content-Type"] = "application/json"
    payload = {
      model: @model,
      messages: messages,
      temperature: temperature,
      max_tokens: max_tokens,
      stream: false
    }
    payload[:response_format] = { type: "json_object" } if json && !@model.to_s.include?("reasoner")
    request.body = payload.to_json

    http = Net::HTTP.new(uri.host, uri.port)
    http.use_ssl = uri.scheme == "https"
    http.open_timeout = 10
    http.read_timeout = 90
    response = http.request(request)

    case response
    when Net::HTTPSuccess
      data = JSON.parse(response.body)
      message = data.dig("choices", 0, "message", "content").to_s
      Response.new(
        content: message.strip,
        tokens: data.dig("usage", "total_tokens"),
        model: data["model"] || @model
      )
    when Net::HTTPUnauthorized
      raise Error.new("La API key de DeepSeek no es válida", status: 401)
    when Net::HTTPPaymentRequired
      raise Error.new("La cuenta de DeepSeek no tiene saldo", status: 402)
    when Net::HTTPTooManyRequests
      raise Error.new("Demasiadas peticiones a DeepSeek, inténtalo en unos segundos", status: 429)
    else
      detail = JSON.parse(response.body).dig("error", "message") rescue response.body.to_s.truncate(200)
      raise Error.new("DeepSeek respondió #{response.code}: #{detail}", status: response.code.to_i)
    end
  rescue JSON::ParserError
    raise Error, "DeepSeek devolvió una respuesta ilegible"
  rescue SocketError, Timeout::Error, Errno::ECONNREFUSED, OpenSSL::SSL::SSLError => e
    raise Error, "No se pudo conectar con DeepSeek (#{e.class})"
  end

  def json(messages, **options)
    response = chat(messages, json: true, **options)
    Response.new(
      content: extract_json(response.content),
      tokens: response.tokens,
      model: response.model
    )
  end

  # DeepSeek Speech to Text. Accepts 16-bit PCM WAV or Ogg Opus up to 8 MB
  # and 120 seconds, and returns the transcript as plain text.
  def transcribe(data:, filename:, content_type: "audio/ogg")
    raise Error, "Falta la API key de DeepSeek" if @api_key.blank?

    uri = URI("#{BASE_URL.delete_suffix('/')}/v1/tools/asr")
    request = Net::HTTP::Post.new(uri)
    request["Authorization"] = "Bearer #{@api_key}"
    request.set_form(
      [ [ "file", data.to_s.b, { filename: filename.presence || "audio.ogg", content_type: content_type.presence || "audio/ogg" } ] ],
      "multipart/form-data"
    )

    http = Net::HTTP.new(uri.host, uri.port)
    http.use_ssl = uri.scheme == "https"
    http.open_timeout = 10
    http.read_timeout = 180
    response = http.request(request)

    case response
    when Net::HTTPSuccess
      text = JSON.parse(response.body)["text"].to_s.strip
      raise Error, "DeepSeek no devolvió ninguna transcripción" if text.blank?
      text
    when Net::HTTPBadRequest
      raise Error.new("El audio no está en un formato compatible (Ogg Opus o WAV)", status: 400)
    when Net::HTTPRequestEntityTooLarge
      raise Error.new("El audio supera el límite de 8 MB de DeepSeek", status: 413)
    when Net::HTTPUnauthorized
      raise Error.new("La API key de DeepSeek no es válida", status: 401)
    when Net::HTTPPaymentRequired
      raise Error.new("La cuenta de DeepSeek no tiene saldo", status: 402)
    when Net::HTTPTooManyRequests
      raise Error.new("DeepSeek está ocupado con otras transcripciones, inténtalo en unos segundos", status: 429)
    else
      detail = JSON.parse(response.body).dig("error", "message") rescue response.body.to_s.truncate(200)
      raise Error.new("DeepSeek respondió #{response.code}: #{detail}", status: response.code.to_i)
    end
  rescue JSON::ParserError
    raise Error, "DeepSeek devolvió una transcripción ilegible"
  rescue SocketError, Timeout::Error, Errno::ECONNREFUSED, OpenSSL::SSL::SSLError => e
    raise Error, "No se pudo conectar con DeepSeek (#{e.class})"
  end

  def self.extract_json(text)
    clean = text.to_s.strip.sub(/\A```(?:json)?\s*/i, "").sub(/\s*```\z/, "")
    JSON.parse(clean)
  rescue JSON::ParserError
    start = clean.index("{")
    finish = clean.rindex("}")
    raise if start.nil? || finish.nil? || finish <= start
    JSON.parse(clean[start..finish])
  end

  private
    def extract_json(text)
      self.class.extract_json(text)
    end
end
