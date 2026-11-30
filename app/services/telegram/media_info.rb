module Telegram
  # Normalizes the media payload of a Telegram message into a common shape.
  class MediaInfo
    def self.call(message)
      new(message).call
    end

    def initialize(message)
      @message = message
    end

    def call
      photos = @message["photo"]
      if photos.is_a?(Array) && photos.any?
        photo = photos.max_by { |item| [ item["width"].to_i * item["height"].to_i, item["file_size"].to_i ] }
        return {
          file_id: photo["file_id"],
          content_type: "image/jpeg",
          filename: "telegram-photo-#{@message['message_id']}.jpg",
          size: photo["file_size"].to_i,
          metadata: {
            "telegram_message_id" => @message["message_id"],
            "width" => photo["width"],
            "height" => photo["height"]
          }
        }
      end

      if (document = @message["document"])
        return {
          file_id: document["file_id"],
          content_type: document["mime_type"].presence || "application/octet-stream",
          filename: document["file_name"].presence || "telegram-document-#{@message['message_id']}.bin",
          size: document["file_size"].to_i,
          metadata: { "telegram_message_id" => @message["message_id"] },
          document: document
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
