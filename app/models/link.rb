class Link < ApplicationRecord
  CONTENT_TYPES = %w[article video post podcast paper repo tweet image book other].freeze
  STATUSES = %w[unread reading archived].freeze
  AI_STATUSES = %w[pending processing completed failed skipped].freeze
  CATEGORIES = [
    "Tecnología", "Inteligencia artificial", "Ciencia", "Diseño", "Programación",
    "Negocios", "Cultura", "Historia", "Salud", "Productividad", "Aprendizaje",
    "Noticias", "Entretenimiento", "Otros"
  ].freeze

  belongs_to :user
  has_many :taggings, dependent: :destroy
  has_many :tags, through: :taggings

  enum :status, STATUSES.index_with(&:itself), default: :unread, validate: true
  enum :content_type, CONTENT_TYPES.index_with(&:itself), default: :article, validate: true
  enum :ai_status, AI_STATUSES.index_with(&:itself), default: :pending, validate: true

  normalizes :title, with: ->(title) { title.to_s.strip.presence }
  normalizes :category, with: ->(category) { category.to_s.strip.presence }
  normalizes :url, with: ->(url) { url.to_s.strip }

  before_validation :assign_url_attributes, on: :create

  validates :url, presence: true
  validates :canonical_url, presence: true, uniqueness: { scope: :user_id }
  validate :url_must_be_http

  scope :recent, -> { order(created_at: :desc) }
  scope :active, -> { where.not(status: "archived") }
  scope :unread, -> { where(status: "unread") }
  scope :reading, -> { where(status: "reading") }
  scope :archived, -> { where(status: "archived") }
  scope :favorites, -> { where(favorite: true) }
  scope :with_ai, -> { where(ai_status: "completed") }

  def self.search(query)
    terms = SearchTerms.call(query)
    return all if terms.empty?

    binds = {}
    conditions = terms.each_with_index.map do |term, index|
      key = :"q#{index}"
      binds[key] = "%#{sanitize_sql_like(term)}%"
      fields = %w[links.title links.description links.summary links.notes links.content links.site_name links.domain links.category]
      field_conditions = fields.map { |field| "unaccent(#{field}) ILIKE unaccent(:#{key})" }
      field_conditions << "unaccent(tags.name) ILIKE unaccent(:#{key})"
      "(#{field_conditions.join(' OR ')})"
    end

    left_joins(:tags).where(conditions.join(" OR "), binds).distinct
  end

  def self.filtered(params)
    links = all
    links = links.active if params[:status].blank?
    links = links.search(params[:q]) if params[:q].present?

    case params[:status]
    when "unread" then links = links.unread
    when "reading" then links = links.reading
    when "archived" then links = links.archived
    when "favorites" then links = links.favorites.active
    when "ai" then links = links.with_ai.active
    end

    if params[:type].present? && CONTENT_TYPES.include?(params[:type])
      links = links.where(content_type: params[:type])
    end

    if params[:category].present?
      links = links.where(category: params[:category])
    end

    if params[:tag].present?
      links = links.joins(:tags).where(tags: { slug: params[:tag] })
    end

    case params[:sort]
    when "oldest" then links.order(created_at: :asc)
    when "title" then links.order(Arel.sql("LOWER(title) ASC"))
    when "reading_time" then links.order(Arel.sql("reading_time ASC NULLS LAST"))
    else links.order(created_at: :desc)
    end
  end

  def self.canonicalize(raw_url)
    UrlNormalizer.call(raw_url)
  end

  def toggle_favorite!
    update!(favorite: !favorite)
  end

  def mark_read!(value = true)
    if value
      update!(status: status == "archived" ? "archived" : "reading", read_at: read_at || Time.current)
    else
      update!(status: "unread", read_at: nil)
    end
  end

  def archive!
    update!(status: "archived")
  end

  def unarchive!
    update!(status: read_at ? "reading" : "unread")
  end

  def apply_tags!(names)
    clean = Array(names).filter_map { |name| name.to_s.strip.downcase.presence }.uniq.first(8)
    new_tags = clean.map { |name| Tag.find_or_create_for(user, name) }
    self.tags = new_tags
    save! if persisted? && changed?
    new_tags
  end

  def add_tags!(names)
    clean = Array(names).filter_map { |name| name.to_s.strip.downcase.presence }.uniq
    new_tags = clean.map { |name| Tag.find_or_create_for(user, name) }
    self.tags = (tags.to_a + new_tags).uniq
    save! if persisted?
    new_tags
  end

  def host
    domain.presence || URI.parse(canonical_url).host
  rescue URI::InvalidURIError
    domain
  end

  def youtube?
    host.to_s.match?(/(youtube\.com|youtu\.be)\z/i)
  end

  def reddit?
    host.to_s.match?(/(^|\.)reddit\.com\z/i)
  end

  def reddit_subreddit
    metadata["subreddit"].presence || canonical_url[%r{/r/([^/]+)}, 1]
  end

  def youtube_id
    metadata["youtube_id"] || UrlNormalizer.youtube_id(canonical_url)
  end

  def thumbnail_url
    if image_url.present?
      return ScreenshotFallback.cover_url(canonical_url) if image_url.include?("image.thum.io")
      return image_url
    end
    return "https://i.ytimg.com/vi/#{youtube_id}/hqdefault.jpg" if youtube? && youtube_id.present?

    ScreenshotFallback.url_for(self)
  end

  def display_title
    title.presence || UrlNormalizer.humanize_url(canonical_url)
  end

  def excerpt(limit: 180)
    (summary.presence || description.presence || content.to_s).to_s.squish.truncate(limit)
  end

  def reading_minutes
    reading_time.presence || begin
      words = (content.presence || description.to_s).split.length
      words.positive? ? [ (words / 220.0).ceil, 1 ].max : nil
    end
  end

  def ai_pending?
    ai_status.in?(%w[pending processing])
  end

  def ai_ready?
    ai_status == "completed"
  end

  def status_label
    { "unread" => "Sin leer", "reading" => "Leyendo", "archived" => "Archivado" }.fetch(status, status)
  end

  def content_type_label
    {
      "article" => "Artículo", "video" => "Vídeo", "post" => "Post", "podcast" => "Podcast",
      "paper" => "Paper", "repo" => "Repositorio", "tweet" => "Tweet", "image" => "Imagen",
      "book" => "Libro", "other" => "Otro"
    }.fetch(content_type, content_type)
  end

  private
    def assign_url_attributes
      return if url.blank?

      self.canonical_url = UrlNormalizer.call(url)
      parsed = URI.parse(canonical_url)
      self.domain = parsed.host.to_s.sub(/\Awww\./, "")
      self.favicon_url ||= "https://www.google.com/s2/favicons?domain=#{domain}&sz=64" if domain.present?
    rescue URI::InvalidURIError
      self.canonical_url = url.strip
    end

    def url_must_be_http
      return if canonical_url.blank?
      uri = URI.parse(canonical_url)
      errors.add(:url, "debe ser una dirección http o https válida") unless uri.is_a?(URI::HTTP) && uri.host.present?
    rescue URI::InvalidURIError
      errors.add(:url, "no es una dirección válida")
    end
end
