class MediaCapture
  Result = Struct.new(:media, :created, :error, keyword_init: true) do
    def success?
      error.nil? && media.present?
    end
  end

  def self.call(user, data:, content_type:, filename: nil, caption: nil, source: "telegram", telegram_file_id: nil, metadata: {}, memory: nil, enqueue_enrichment: true)
    new(user, data: data, content_type: content_type, filename: filename, caption: caption,
        source: source, telegram_file_id: telegram_file_id, metadata: metadata,
        memory: memory, enqueue_enrichment: enqueue_enrichment).call
  end

  def initialize(user, data:, content_type:, filename:, caption:, source:, telegram_file_id:, metadata:, memory:, enqueue_enrichment:)
    @user = user
    @data = data.to_s.b
    @content_type = content_type.to_s.presence || "application/octet-stream"
    @filename = sanitize_filename(filename)
    @caption = caption.to_s.strip.presence
    @source = source
    @telegram_file_id = telegram_file_id
    @metadata = metadata || {}
    @memory = memory
    @enqueue_enrichment = enqueue_enrichment
  end

  def call
    return Result.new(error: "El archivo está vacío.") if @data.empty?
    if @data.bytesize > MediaItem::MAX_BYTES
      return Result.new(error: "El archivo supera el límite de #{MediaItem::MAX_BYTES / 1.megabyte} MB.")
    end

    kind = MediaKind.call(@content_type, @filename)
    media = @user.media_items.new(
      kind: kind,
      filename: @filename,
      content_type: @content_type,
      file_data: @data,
      caption: @caption,
      source: @source,
      telegram_file_id: @telegram_file_id,
      memory: @memory,
      metadata: @metadata
    )

    if media.save
      MediaEnrichmentJob.perform_later(media.id) if @enqueue_enrichment
      Result.new(media: media, created: true)
    else
      Result.new(media: media, error: media.errors.full_messages.to_sentence, created: false)
    end
  end

  private
    def sanitize_filename(name)
      base = File.basename(name.to_s).strip
      return fallback_filename if base.blank? || base == "."

      base[0, 160]
    end

    def fallback_filename
      extension = {
        "image/jpeg" => "jpg", "image/png" => "png", "image/webp" => "webp", "image/gif" => "gif",
        "audio/ogg" => "ogg", "audio/mpeg" => "mp3", "application/pdf" => "pdf"
      }.fetch(@content_type, "bin")
      "telegram-#{Time.current.to_i}.#{extension}"
    end
end
