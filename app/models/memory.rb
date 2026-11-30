class Memory < ApplicationRecord
  KINDS = %w[note object place event secret].freeze
  STATUSES = %w[draft active archived].freeze
  RECURRENCES = %w[none yearly].freeze
  AI_STATUSES = %w[pending processing completed failed skipped].freeze
  KIND_LABELS = {
    "note" => "Nota", "object" => "Objeto", "place" => "Lugar",
    "event" => "Evento", "secret" => "Secreto"
  }.freeze

  belongs_to :user
  has_one :media_item, dependent: :destroy
  has_many :memory_reminders, dependent: :destroy

  encrypts :secret

  enum :kind, KINDS.index_with(&:itself), default: :note, validate: true
  enum :status, STATUSES.index_with(&:itself), default: :active, validate: true
  enum :recurrence, RECURRENCES.index_with(&:itself), default: :none, prefix: true, validate: true
  enum :ai_status, AI_STATUSES.index_with(&:itself), default: :pending, validate: true

  before_validation :set_next_occurrence
  after_save :reschedule_reminders, if: :schedule_changed?

  validates :title, length: { maximum: 160 }, allow_blank: true
  validates :body, length: { maximum: 20_000 }, allow_blank: true

  scope :active, -> { where(status: "active") }
  scope :drafts, -> { where(status: "draft") }
  scope :recent, -> { order(created_at: :desc) }
  scope :upcoming, -> {
    active.where(kind: "event").where.not(next_occurrence_at: nil)
          .where("next_occurrence_at >= ?", Time.current.beginning_of_day)
          .order(:next_occurrence_at)
  }
  scope :past_events, -> {
    active.where(kind: "event").where.not(next_occurrence_at: nil)
          .where("next_occurrence_at < ?", Time.current.beginning_of_day)
          .order(next_occurrence_at: :desc)
  }

  def self.search(query)
    term = query.to_s.strip
    return all if term.blank?

    sanitized = "%#{sanitize_sql_like(term)}%"
    where.not(kind: "secret").where(
      "unaccent(memories.title) ILIKE unaccent(:q) OR unaccent(memories.body) ILIKE unaccent(:q) " \
      "OR unaccent(memories.location_name) ILIKE unaccent(:q) OR unaccent(memories.address) ILIKE unaccent(:q)",
      q: sanitized
    )
  end

  def self.search_secrets(query)
    term = query.to_s.strip
    return where(kind: "secret") if term.blank?

    sanitized = "%#{sanitize_sql_like(term)}%"
    where(kind: "secret").where(
      "unaccent(memories.title) ILIKE unaccent(:q) OR unaccent(memories.secret_label) ILIKE unaccent(:q) " \
      "OR unaccent(memories.secret_username) ILIKE unaccent(:q)",
      q: sanitized
    )
  end

  def display_title
    title.presence ||
      body.to_s.squish.truncate(90).presence ||
      secret_label.presence ||
      location_name.presence ||
      KIND_LABELS.fetch(kind, "Recuerdo")
  end

  def excerpt(limit: 200)
    (ai_summary || body.presence || secret_label.presence || location_name.presence || address.presence || kind_label).to_s.squish.truncate(limit)
  end

  def ai_summary
    metadata.to_h["summary"].presence
  end

  def tags_text
    tags_list.join(", ")
  end

  def tags_text=(value)
    self.tags = value.to_s.split(",").map { |tag| tag.strip.downcase }.reject(&:blank?).uniq.first(8)
  end

  def kind_label
    KIND_LABELS.fetch(kind, "Recuerdo")
  end

  def date_label
    return if next_occurrence_at.blank?
    time = next_occurrence_at.in_time_zone
    if all_day?
      time.strftime("%-d %b %Y")
    else
      time.strftime("%-d %b %Y · %H:%M")
    end
  end

  def short_date_label
    return if next_occurrence_at.blank?
    next_occurrence_at.in_time_zone.strftime("%-d %b")
  end

  def tags_list
    Array(tags).filter_map { |tag| tag.to_s.strip.downcase.presence }.uniq
  end

  def reminder_offsets
    meta = metadata.to_h
    if meta.key?("reminder_offsets")
      Array(meta["reminder_offsets"]).filter_map { |value| Integer(value) rescue nil }.uniq
    else
      default_reminder_offsets
    end
  end

  def default_reminder_offsets
    all_day? ? [ -1440 ] : [ -1440, -60 ]
  end

  def has_location?
    latitude.present? && longitude.present?
  end

  def maps_url
    return if address.blank? && !has_location?
    return "https://www.google.com/maps/search/?api=1&query=#{ERB::Util.url_encode([ location_name, address ].compact_blank.join(', '))}" unless has_location?

    "https://www.google.com/maps/search/?api=1&query=#{latitude},#{longitude}"
  end

  def openstreetmap_url
    return unless has_location?
    "https://www.openstreetmap.org/?mlat=#{latitude}&mlon=#{longitude}#map=17/#{latitude}/#{longitude}"
  end

  def awaiting
    metadata.to_h["awaiting"].presence
  end

  def awaiting=(value)
    self.metadata = metadata.to_h.merge("awaiting" => value).compact_blank
  end

  def reminder_sent?
    memory_reminders.where.not(sent_at: nil).exists?
  end

  def refresh_next_occurrence!
    fresh = compute_next_occurrence
    return if fresh == next_occurrence_at

    update_columns(next_occurrence_at: fresh)
    MemorySchedule.call(self)
  end

  private
    def set_next_occurrence
      self.next_occurrence_at = compute_next_occurrence
    end

    def compute_next_occurrence
      return nil unless kind == "event" && event_at.present?

      return event_at unless recurrence == "yearly"

      now = Time.zone.now
      reference = all_day? ? now.beginning_of_day : now
      candidate = event_at.in_time_zone.change(year: reference.year)
      candidate += 1.year if candidate < reference
      candidate
    rescue ArgumentError
      # 29 February in a non-leap year.
      event_at.in_time_zone.change(year: reference.year, day: 28)
    end

    def schedule_changed?
      return true if saved_change_to_kind? || saved_change_to_event_at? ||
        saved_change_to_all_day? || saved_change_to_recurrence?

      return false unless saved_change_to_metadata?

      before, after = saved_change_to_metadata
      (before.to_h["reminder_offsets"]) != (after.to_h["reminder_offsets"])
    end

    def reschedule_reminders
      MemorySchedule.call(self)
    end
end
