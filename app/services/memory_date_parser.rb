# Parses the dates people type from Telegram: 12/06/2027 21:00, 2027-06-12,
# "12 de junio de 2027 a las 21:00", "hoy", "mañana"…
class MemoryDateParser
  Result = Struct.new(:time, :all_day, keyword_init: true)

  MONTHS = {
    "enero" => 1, "febrero" => 2, "marzo" => 3, "abril" => 4,
    "mayo" => 5, "junio" => 6, "julio" => 7, "agosto" => 8,
    "septiembre" => 9, "setiembre" => 9, "octubre" => 10,
    "noviembre" => 11, "diciembre" => 12
  }.freeze

  def self.call(text)
    new(text).call
  end

  def initialize(text)
    @text = text.to_s.strip
  end

  def call
    return nil if @text.blank?

    normalized = @text.downcase.squish
    relative = relative_date(normalized)
    return relative if relative

    parse_iso(normalized) || parse_numeric(normalized) || parse_spanish(normalized)
  rescue ArgumentError, RangeError
    nil
  end

  private
    def relative_date(text)
      date = case text
      when "hoy" then Date.current
      when "mañana", "manana" then Date.current + 1
      when "pasado mañana", "pasado manana" then Date.current + 2
      end
      return if date.nil?

      Result.new(time: date.in_time_zone.beginning_of_day, all_day: true)
    end

    def parse_iso(text)
      match = text.match(/\A(\d{4})-(\d{2})-(\d{2})(?:[t ](\d{1,2}):(\d{2}))?/)
      return unless match

      build(match[1].to_i, match[2].to_i, match[3].to_i, match[4]&.to_i, match[5]&.to_i || 0)
    end

    def parse_numeric(text)
      match = text.match(/\A(\d{1,2})[\/\-.](\d{1,2})(?:[\/\-.](\d{2,4}))?(?:\s+(?:a\s+las\s+)?(\d{1,2})[:h.](\d{2}))?/)
      return unless match

      day = match[1].to_i
      month = match[2].to_i
      year = match[3] ? normalize_year(match[3].to_i) : inferred_year(day, month)
      hour = match[4]&.to_i
      minute = match[5]&.to_i || 0
      build(year, month, day, hour, minute)
    end

    def parse_spanish(text)
      match = text.match(/\A(\d{1,2})\s+de\s+([a-záéíóúüñ]+)(?:\s+de\s+(\d{4}))?(?:\s+(?:a\s+las\s+)?(\d{1,2})[:h.](\d{2}))?/)
      return unless match

      month = MONTHS[match[2]]
      return if month.nil?

      day = match[1].to_i
      year = match[3] ? match[3].to_i : inferred_year(day, month)
      hour = match[4]&.to_i
      minute = match[5]&.to_i || 0
      build(year, month, day, hour, minute)
    end

    def build(year, month, day, hour, minute)
      time = Time.zone.local(year, month, day, hour || 0, minute || 0)
      Result.new(time: time, all_day: hour.nil?)
    end

    def normalize_year(year)
      year < 100 ? 2000 + year : year
    end

    def inferred_year(day, month)
      candidate = Time.zone.local(Date.current.year, month, day)
      candidate < Time.current.beginning_of_day ? Date.current.year + 1 : Date.current.year
    end
end
