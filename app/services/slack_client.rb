require "net/http"
require "json"

class SlackClient
  BASE_URL = "https://slack.com/api".freeze

  class Error < StandardError; end

  def initialize(token)
    @token = token.to_s.strip
  end

  def configured?
    @token.present?
  end

  def auth_test
    call("auth.test")
  end

  def conversation_history(channel:, cursor: nil, limit: 200)
    call("conversations.history", channel: channel, cursor: cursor, limit: limit)
  end

  def conversation_replies(channel:, ts:, cursor: nil, limit: 200)
    call("conversations.replies", channel: channel, ts: ts, cursor: cursor, limit: limit)
  end

  def conversation_info(channel)
    call("conversations.info", channel: channel)
  end

  def self.channel_id(input)
    value = input.to_s.strip
    return value unless value.include?("://")

    match = value.match(%r{/archives/([CGD][A-Z0-9]{6,})}i) ||
            value.match(/\A([CGD][A-Z0-9]{6,})\z/i)
    match ? match[1].upcase : value
  end

  private
    def call(method, **params)
      raise Error, "Falta el token de Slack" if @token.blank?

      uri = URI("#{BASE_URL}/#{method}")
      uri.query = URI.encode_www_form(params.compact)
      request = Net::HTTP::Get.new(uri)
      request["Authorization"] = "Bearer #{@token}"

      http = Net::HTTP.new(uri.host, uri.port)
      http.use_ssl = true
      http.open_timeout = 8
      http.read_timeout = 25
      response = http.request(request)
      data = JSON.parse(response.body) rescue {}

      unless data["ok"]
        raise Error, friendly_error(data["error"], data["needed"])
      end

      data
    rescue SocketError, Timeout::Error, Errno::ECONNREFUSED, OpenSSL::SSL::SSLError => e
      raise Error, "No se pudo conectar con Slack (#{e.class})"
    end

    def friendly_error(code, needed = nil)
      case code
      when "invalid_auth", "not_authed" then "El token de Slack no es válido."
      when "missing_scope" then "Al token le faltan permisos#{needed.present? ? ": #{needed}" : ""}."
      when "not_in_channel" then "El bot no está dentro de ese canal. Invítalo al canal primero."
      when "channel_not_found" then "No encuentro ese canal. Revisa el ID o el enlace."
      when "ratelimited" then "Slack ha limitado las peticiones. Espera un minuto y vuelve a intentarlo."
      else "Slack respondió con un error: #{code.presence || "desconocido"}"
      end
    end
end
