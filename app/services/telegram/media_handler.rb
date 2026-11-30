module Telegram
  # Downloads photos, documents, audio, voice notes and videos sent to the bot
  # and stores them as MediaItem records. HTML documents become Guides.
  class MediaHandler
    def self.call(user, message, client:)
      new(user, message, client: client).call
    end

    def initialize(user, message, client:)
      @user = user
      @message = message
      @client = client
    end

    def call
      if (document = @message["document"]) && html_document?(document)
        return handle_guide(document)
      end

      info = Telegram::MediaInfo.call(@message)
      return nil if info.nil?
      return "El archivo supera el límite de #{MediaItem::MAX_BYTES / 1.megabyte} MB." if info[:size].to_i > MediaItem::MAX_BYTES

      file = @client.get_file(info[:file_id])
      data = @client.download_file(file["file_path"])
      result = MediaCapture.call(
        @user,
        data: data,
        content_type: info[:content_type],
        filename: info[:filename],
        caption: caption,
        telegram_file_id: info[:file_id],
        metadata: info[:metadata]
      )

      if result.success?
        media = result.media
        status = media.audio? ? "Lo estoy transcribiendo y clasificando con IA." : "Lo estoy clasificando con IA."
        "Guardado: <b>#{ERB::Util.html_escape(media.display_title)}</b>\n" \
          "#{media.kind_label} · #{media.size_label}\n#{status}"
      else
        "No he podido guardar el archivo: #{ERB::Util.html_escape(result.error)}"
      end
    rescue TelegramClient::Error => e
      "No he podido descargar el archivo de Telegram: #{ERB::Util.html_escape(e.message)}"
    end

    private
      def html_document?(document)
        Guide::HTML_TYPES.include?(document["mime_type"].to_s.downcase) ||
          Guide::HTML_EXTENSIONS.include?(File.extname(document["file_name"].to_s).delete_prefix(".").downcase)
      end

      def handle_guide(document)
        size = document["file_size"].to_i
        if size > Guide::MAX_BYTES
          return "La guía supera el límite de #{Guide::MAX_BYTES / 1.megabyte} MB."
        end

        file = @client.get_file(document["file_id"])
        data = @client.download_file(file["file_path"])
        result = GuideCapture.call(
          @user,
          data: data,
          filename: document["file_name"].presence || "telegram-guide-#{@message['message_id']}.html",
          content_type: document["mime_type"],
          source: "telegram"
        )

        if result.success?
          guide = result.guide
          "Guía guardada: <b>#{ERB::Util.html_escape(guide.display_title)}</b>\n" \
            "HTML · #{guide.size_label}\nÁbrela en #{AppUrl.path("/guides/#{guide.id}")}"
        else
          "No he podido guardar la guía: #{ERB::Util.html_escape(result.error)}"
        end
      rescue TelegramClient::Error => e
        "No he podido descargar la guía: #{ERB::Util.html_escape(e.message)}"
      end

      def caption
        @message["caption"].to_s.strip.presence
      end
  end
end
