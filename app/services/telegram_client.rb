require "net/http"
require "json"

class TelegramClient
  BASE_URL = "https://api.telegram.org".freeze

  class Error < StandardError; end

  def initialize(token)
    @token = token.to_s.strip
  end

  def configured?
    @token.present?
  end

  def get_me
    call("getMe")
  end

  def get_updates(offset: 0, timeout: 0, limit: 20)
    call("getUpdates", offset: offset, timeout: timeout, limit: limit, allowed_updates: [ "message", "callback_query" ])
  end

  def send_message(chat_id, text, parse_mode: "HTML", reply_markup: nil)
    params = { chat_id: chat_id, text: text, parse_mode: parse_mode, disable_web_page_preview: true }
    params[:reply_markup] = reply_markup if reply_markup.present?
    call("sendMessage", **params)
  end

  def answer_callback_query(callback_query_id, text: nil)
    params = { callback_query_id: callback_query_id }
    params[:text] = text if text.present?
    call("answerCallbackQuery", **params)
  end

  def get_file(file_id)
    call("getFile", file_id: file_id)
  end

  def download_file(file_path)
    raise Error, "Telegram no devolvió una ruta de archivo" if file_path.blank?

    uri = URI("#{BASE_URL}/file/bot#{@token}/#{file_path}")
    http = Net::HTTP.new(uri.host, uri.port)
    http.use_ssl = true
    http.open_timeout = 8
    http.read_timeout = 90
    request = Net::HTTP::Get.new(uri)
    response = http.request(request)
    raise Error, "Telegram respondió #{response.code} al descargar el archivo" unless response.is_a?(Net::HTTPSuccess)

    response.body.to_s.b
  rescue SocketError, Timeout::Error, Errno::ECONNREFUSED, OpenSSL::SSL::SSLError => e
    raise Error, "No se pudo descargar el archivo de Telegram (#{e.class})"
  end

  def set_webhook(url, secret_token: nil)
    call("setWebhook", url: url, secret_token: secret_token)
  end

  def delete_webhook
    call("deleteWebhook")
  end

  private
    def call(method, **params)
      raise Error, "Falta el token del bot de Telegram" if @token.blank?

      uri = URI("#{BASE_URL}/bot#{@token}/#{method}")
      request = Net::HTTP::Post.new(uri)
      request["Content-Type"] = "application/json"
      request.body = params.to_json
      http = Net::HTTP.new(uri.host, uri.port)
      http.use_ssl = true
      http.open_timeout = 6
      http.read_timeout = 20
      response = http.request(request)
      data = JSON.parse(response.body) rescue {}
      raise Error, data["description"].presence || "Telegram respondió #{response.code}" unless data["ok"]

      data["result"]
    rescue SocketError, Timeout::Error, Errno::ECONNREFUSED, OpenSSL::SSL::SSLError => e
      raise Error, "No se pudo conectar con Telegram (#{e.class})"
    end
end
