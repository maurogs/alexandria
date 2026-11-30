module Telegram
  # Downloads photos, documents, audio, voice notes and videos sent to the bot
  # and stores them as MediaItem records.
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
      info = media_info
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
      def caption
        @message["caption"].to_s.strip.presence
      end

      def media_info
        if (photos = @message["photo"]).is_a?(Array) && photos.any?
          photo = photos.max_by { |item| [ item["width"].to_i * item["height"].to_i, item["file_size"].to_i ] }
          return {
            file_id: photo["file_id"],
            content_type: "image/jpeg",
            filename: "telegram-photo-#{@message['message_id']}.jpg",
            size: photo["file_size"].to_i,
            metadata: { "telegram_message_id" => @message["message_id"], "width" => photo["width"], "height" => photo["height"] }
          }
        end

        if (document = @message["document"])
          return {
            file_id: document["file_id"],
            content_type: document["mime_type"].presence || "application/octet-stream",
            filename: document["file_name"].presence || "telegram-document-#{@message['message_id']}.bin",
            size: document["file_size"].to_i,
            metadata: { "telegram_message_id" => @message["message_id"] }
          }
        end

        if (audio = @message["audio"])
          return {
            file_id: audio["file_id"],
            content_type: audio["mime_type"].presence || "audio/mpeg",
            filename: audio["file_name"].presence || "telegram-audio-#{@message['message_id']}.mp3",
            size: audio["file_size"].to_i,
            metadata: {
              "telegram_message_id" => @message["message_id"],
              "duration" => audio["duration"],
              "title" => audio["title"],
              "performer" => audio["performer"]
            }.compact
          }
        end

        if (voice = @message["voice"])
          return {
            file_id: voice["file_id"],
            content_type: voice["mime_type"].presence || "audio/ogg",
            filename: "telegram-voice-#{@message['message_id']}.ogg",
            size: voice["file_size"].to_i,
            metadata: { "telegram_message_id" => @message["message_id"], "duration" => voice["duration"] }.compact
          }
        end

        if (video = @message["video"])
          return {
            file_id: video["file_id"],
            content_type: video["mime_type"].presence || "video/mp4",
            filename: video["file_name"].presence || "telegram-video-#{@message['message_id']}.mp4",
            size: video["file_size"].to_i,
            metadata: { "telegram_message_id" => @message["message_id"], "duration" => video["duration"] }.compact
          }
        end

        nil
      end
  end
end
