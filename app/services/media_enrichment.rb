# Extracts text and runs DeepSeek classification for an uploaded Telegram file.
class MediaEnrichment
  def self.call(media)
    new(media).call
  end

  def initialize(media)
    @media = media
    @user = media.user
  end

  def call
    @media.update_columns(ai_status: "processing", ai_error: nil)
    broadcast
    text = MediaTextExtractor.call(@media)

    if @user.deepseek_configured?
      Ai::MediaClassifier.call(@media, text: text)
    else
      apply_heuristic(text)
    end

    @media.reload
    broadcast
  rescue StandardError => e
    Rails.logger.error("MediaEnrichment failed for ##{@media.id}: #{e.class} #{e.message}")
    @media.update_columns(ai_status: "failed", ai_error: e.message.to_s.truncate(500)) if @media.persisted?
    broadcast
    raise
  end

  private
    def broadcast
      Turbo::StreamsChannel.broadcast_replace_to(
        [ @user, :links ],
        target: ActionView::RecordIdentifier.dom_id(@media),
        partial: "media_items/card",
        locals: { media: @media }
      )
      Turbo::StreamsChannel.broadcast_replace_to(
        [ @user, :links ],
        target: ActionView::RecordIdentifier.dom_id(@media, :ai_panel),
        partial: "media_items/ai_panel",
        locals: { media: @media }
      )
    rescue StandardError => e
      Rails.logger.warn("Media broadcast failed for ##{@media.id}: #{e.message}")
    end
    def apply_heuristic(text)
      title = @media.caption.to_s.squish.truncate(100).presence ||
        File.basename(@media.filename.to_s, ".*").to_s.tr("_-", " ").squish.presence ||
        @media.kind_label
      summary = @media.caption.presence.presence || "#{@media.kind_label} guardado desde Telegram."
      terms = SearchTerms.call("#{@media.caption} #{text}".strip).first(4)
      tags = ([ @media.kind_label.downcase, "telegram" ] + terms).uniq.first(6)

      @media.update_columns(
        title: title,
        summary: summary,
        key_points: [],
        category: "Otros",
        tags: tags,
        ai_status: "skipped",
        ai_processed_at: Time.current,
        ai_error: nil
      )
    end
end
