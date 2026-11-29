# Orchestrates metadata fetching + heuristic classification + AI enrichment.
class LinkEnrichment
  def self.call(link, refetch: false)
    new(link, refetch: refetch).call
  end

  def initialize(link, refetch: false)
    @link = link
    @user = link.user
    @refetch = refetch
  end

  def call
    @link.update_columns(ai_status: "processing", ai_error: nil)
    broadcast

    fetch_metadata if should_fetch?
    if @link.image_url.blank? && (fallback = ScreenshotFallback.url_for(@link))
      @link.image_url = fallback
      @link.metadata = @link.metadata.merge("screenshot_fallback" => true)
    end
    @link.title = TitleFromUrl.call(@link.canonical_url) if @link.title.blank?
    heuristic = HeuristicClassifier.new(@link)
    heuristic.call
    @link.save!
    @link.add_tags!(heuristic.suggested_tags) unless @user.deepseek_configured?
    broadcast

    if @user.deepseek_configured?
      Ai::Classifier.call(@link)
    else
      @link.update_columns(ai_status: "skipped")
    end

    @link.reload
    broadcast
    @link
  rescue StandardError => e
    Rails.logger.error("LinkEnrichment failed for ##{@link.id}: #{e.class} #{e.message}")
    @link.update_columns(ai_status: "failed", ai_error: e.message.to_s.truncate(500)) if @link.persisted?
    broadcast
    raise
  end

  private
    def should_fetch?
      @refetch || @link.title.blank? || @link.image_url.blank? || @link.content.blank?
    end

    def fetch_metadata
      result = MetadataFetcher.call(@link.canonical_url)
      return if result.nil?

      attributes = {
        title: result.title.presence || @link.title,
        description: result.description.presence || @link.description,
        image_url: result.image_url.presence || @link.image_url,
        favicon_url: result.favicon_url.presence || @link.favicon_url,
        site_name: result.site_name.presence || @link.site_name,
        author: result.author.presence || @link.author,
        published_at: result.published_at.presence || @link.published_at,
        content: result.content.presence || @link.content,
        word_count: result.word_count.presence || @link.word_count,
        language: result.language.presence || @link.language,
        content_type: result.content_type.presence || @link.content_type,
        metadata: @link.metadata.merge(result.metadata || {}).compact
      }
      @link.assign_attributes(attributes.compact)
    rescue MetadataFetcher::FetchError => e
      @link.metadata = @link.metadata.merge("fetch_error" => e.message)
      Rails.logger.info("Metadata fetch failed for #{@link.canonical_url}: #{e.message}")
    end

    def broadcast
      return if @user.blank? || @link.id.blank?

      Turbo::StreamsChannel.broadcast_replace_to(
        [ @user, :links ],
        target: ActionView::RecordIdentifier.dom_id(@link),
        partial: "links/card",
        locals: { link: @link }
      )
      Turbo::StreamsChannel.broadcast_replace_to(
        [ @user, :links ],
        target: ActionView::RecordIdentifier.dom_id(@link, :ai_panel),
        partial: "links/ai_panel",
        locals: { link: @link }
      )
      Turbo::StreamsChannel.broadcast_replace_to(
        [ @user, :links ],
        target: ActionView::RecordIdentifier.dom_id(@link, :detail),
        partial: "links/detail_header",
        locals: { link: @link }
      )
      Turbo::StreamsChannel.broadcast_replace_to(
        [ @user, :links ],
        target: ActionView::RecordIdentifier.dom_id(@link, :media),
        partial: "links/detail_media",
        locals: { link: @link }
      )
      Turbo::StreamsChannel.broadcast_replace_to(
        [ @user, :links ],
        target: ActionView::RecordIdentifier.dom_id(@link, :meta),
        partial: "links/detail_meta",
        locals: { link: @link }
      )
    rescue StandardError => e
      Rails.logger.warn("Broadcast failed for link ##{@link.id}: #{e.message}")
    end
end
