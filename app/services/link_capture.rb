# Single entry point for capturing a URL from any surface (web, share sheet,
# API, Telegram) with sane de-duplication.
class LinkCapture
  Result = Struct.new(:link, :created, :error, keyword_init: true) do
    def success?
      error.nil? && link.present?
    end
  end

  def self.call(user, url:, title: nil, notes: nil, tags: nil, created_at: nil)
    new(user, url: url, title: title, notes: notes, tags: tags, created_at: created_at).call
  end

  def initialize(user, url:, title: nil, notes: nil, tags: nil, created_at: nil)
    @user = user
    @raw_url = url.to_s.strip
    @title = title.to_s.strip.presence
    @notes = notes.to_s.strip.presence
    @tags = Array(tags).filter_map { |tag| tag.to_s.strip.presence }
    @created_at = created_at
  end

  def call
    return Result.new(error: "No he encontrado ninguna URL en el mensaje.") if @raw_url.blank?

    canonical = UrlNormalizer.call(@raw_url)
    existing = @user.links.find_by(canonical_url: canonical)
    return Result.new(link: existing, created: false) if existing

    link = @user.links.new(url: @raw_url, title: @title, notes: @notes)
    link.created_at = @created_at if @created_at
    if link.save
      link.apply_tags!(@tags) if @tags.any?
      LinkEnrichmentJob.perform_later(link.id)
      Result.new(link: link, created: true)
    else
      Result.new(link: link, error: link.errors.full_messages.to_sentence, created: false)
    end
  rescue ActiveRecord::RecordNotUnique
    Result.new(link: @user.links.find_by(canonical_url: canonical), created: false)
  end
end
