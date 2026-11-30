# Transcribes Telegram voice notes with DeepSeek Speech to Text.
# DeepSeek accepts Ogg Opus or 16-bit PCM WAV, up to 8 MB and 120 seconds.
class AudioTranscription
  MAX_BYTES = 8.megabytes
  MAX_SECONDS = 120
  SUPPORTED_CONTENT_TYPES = %w[
    audio/ogg audio/opus audio/oga audio/wav audio/x-wav audio/wave audio/vnd.wave
  ].freeze
  SUPPORTED_EXTENSIONS = %w[ogg opus oga wav].freeze

  Result = Struct.new(:text, :error, keyword_init: true) do
    def success?
      text.present?
    end
  end

  def self.call(media, client:)
    new(media, client: client).call
  end

  def initialize(media, client:)
    @media = media
    @client = client
  end

  def call
    unless transcribable?
      return Result.new(error: skip_reason)
    end

    text = @client.transcribe(
      data: @media.file_data,
      filename: @media.filename,
      content_type: @media.file_type
    )
    Result.new(text: text)
  rescue DeepSeekClient::Error => e
    Result.new(error: e.message)
  end

  def transcribable?
    @media.audio? && supported_format? && within_size? && within_duration?
  end

  private
    def supported_format?
      SUPPORTED_CONTENT_TYPES.include?(@media.content_type.to_s.downcase) ||
        SUPPORTED_EXTENSIONS.include?(File.extname(@media.filename.to_s).delete_prefix(".").downcase)
    end

    def within_size?
      @media.file_data.to_s.bytesize <= MAX_BYTES
    end

    def within_duration?
      duration = @media.metadata.to_h["duration"].to_i
      duration.zero? || duration <= MAX_SECONDS
    end

    def skip_reason
      return "Solo se transcriben audios Ogg Opus o WAV." unless supported_format?
      return "El audio supera el límite de 8 MB de DeepSeek." unless within_size?
      return "DeepSeek solo transcribe audios de hasta 120 segundos." unless within_duration?

      "Este archivo no se puede transcribir."
    end
end
