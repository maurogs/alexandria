class Guide < ApplicationRecord
  AI_STATUSES = %w[pending processing completed failed skipped].freeze
  HTML_EXTENSIONS = %w[html htm].freeze
  HTML_TYPES = %w[text/html application/xhtml+xml].freeze
  MAX_BYTES = 15.megabytes

  belongs_to :user

  enum :ai_status, AI_STATUSES.index_with(&:itself), default: :pending, validate: true

  before_validation :set_byte_size

  validates :file_data, presence: true
  validate :file_size_within_limit

  scope :recent, -> { order(created_at: :desc) }

  def self.search(query)
    term = query.to_s.strip
    return all if term.blank?

    sanitized = "%#{sanitize_sql_like(term)}%"
    where(
      "unaccent(guides.title) ILIKE unaccent(:q) OR unaccent(guides.summary) ILIKE unaccent(:q) " \
      "OR unaccent(guides.filename) ILIKE unaccent(:q) OR unaccent(guides.text_content) ILIKE unaccent(:q)",
      q: sanitized
    )
  end

  def display_title
    title.presence ||
      File.basename(filename.to_s, ".*").to_s.tr("_-", " ").squish.presence ||
      "Guía"
  end

  def excerpt(limit: 220)
    (summary.presence || text_content.presence || "Documento HTML interactivo").to_s.squish.truncate(limit)
  end

  def extension
    File.extname(filename.to_s).delete_prefix(".").upcase.presence || "HTML"
  end

  def size_label
    ActiveSupport::NumberHelper.number_to_human_size(byte_size.to_i)
  end

  def html?
    HTML_TYPES.include?(content_type.to_s.downcase) ||
      HTML_EXTENSIONS.include?(File.extname(filename.to_s).delete_prefix(".").downcase)
  end

  def tags_list
    Array(tags).filter_map { |tag| tag.to_s.strip.downcase.presence }.uniq
  end

  private
    def set_byte_size
      self.byte_size = file_data.to_s.bytesize if file_data.present?
    end

    def file_size_within_limit
      return if file_data.blank?
      if file_data.to_s.bytesize > MAX_BYTES
        errors.add(:file_data, "supera el límite de #{MAX_BYTES / 1.megabyte} MB")
      end
    end
end
