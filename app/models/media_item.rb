class MediaItem < ApplicationRecord
  KINDS = %w[image pdf audio video document].freeze
  AI_STATUSES = %w[pending processing completed failed skipped].freeze
  MAX_BYTES = 15.megabytes

  belongs_to :user
  belongs_to :memory, optional: true

  enum :kind, KINDS.index_with(&:itself), default: :document, validate: true
  enum :ai_status, AI_STATUSES.index_with(&:itself), default: :pending, validate: true

  before_validation :assign_kind
  before_validation :set_byte_size

  validates :file_data, presence: true
  validate :file_size_within_limit

  scope :recent, -> { order(created_at: :desc) }
  scope :in_gallery, -> { where(memory_id: nil) }
  scope :with_ai, -> { where(ai_status: "completed") }

  def self.search(query)
    term = query.to_s.strip
    return all if term.blank?

    sanitized = "%#{sanitize_sql_like(term)}%"
    where(
      "media_items.title ILIKE :q OR media_items.caption ILIKE :q OR media_items.filename ILIKE :q " \
      "OR media_items.summary ILIKE :q OR media_items.category ILIKE :q OR media_items.transcript ILIKE :q",
      q: sanitized
    )
  end

  def display_title
    title.presence || caption.to_s.squish.truncate(100).presence ||
      File.basename(filename.to_s, ".*").to_s.tr("_-", " ").squish.presence || "Archivo"
  end

  def excerpt(limit: 180)
    (summary.presence || caption.presence || "#{kind_label} enviado desde Telegram").to_s.squish.truncate(limit)
  end

  def kind_label
    { "image" => "Fotografía", "pdf" => "PDF", "audio" => "Audio", "video" => "Vídeo", "document" => "Documento" }.fetch(kind, "Archivo")
  end

  def extension
    File.extname(filename.to_s).delete_prefix(".").upcase.presence
  end

  def size_label
    ActiveSupport::NumberHelper.number_to_human_size(byte_size.to_i)
  end

  def inline_safe?
    (image? && %w[image/png image/jpeg image/gif image/webp].include?(content_type.to_s)) ||
      (audio? && content_type.to_s.start_with?("audio/")) ||
      (video? && content_type.to_s.start_with?("video/"))
  end

  def file_type
    content_type.presence || "application/octet-stream"
  end

  private
    def assign_kind
      detected = MediaKind.call(content_type, filename)
      self.kind = detected if kind.blank? || (kind == "document" && detected != "document")
    end

    def set_byte_size
      self.byte_size = file_data.to_s.bytesize if file_data.present?
    end

    def file_size_within_limit
      return if file_data.blank?
      errors.add(:file_data, "supera el límite de #{MAX_BYTES / 1.megabyte} MB") if file_data.to_s.bytesize > MAX_BYTES
    end
end
