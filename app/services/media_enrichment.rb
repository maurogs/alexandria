# Extracts text (or transcribes audio) and runs DeepSeek classification
# for a file uploaded from Telegram.
class MediaEnrichment
  def self.call(media, client: nil)
    new(media, client: client).call
  end

  def initialize(media, client: nil)
    @media = media
    @user = media.user
    @client = client || build_client
  end

  def call
    @media.update_columns(ai_status: "processing", ai_error: nil)
    broadcast
    transcript = transcribe
    text = combined_text(transcript)

    if @client&.configured?
      Ai::MediaClassifier.new(@media, text: text, client: @client).call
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
    def build_client
      return nil unless @user.deepseek_configured?

      DeepSeekClient.new(api_key: @user.api_key, model: @user.deepseek_model)
    end

    def transcribe
      return nil if @client.nil? || !@media.audio?

      result = AudioTranscription.call(@media, client: @client)
      if result.success?
        @media.update_columns(transcript: result.text)
        result.text
      else
        if result.error.present?
          @media.update_columns(metadata: @media.metadata.merge("transcription_error" => result.error))
        end
        nil
      end
    end

    def combined_text(transcript)
      [ MediaTextExtractor.call(@media), transcript ].compact_blank.join("\n\n")
    end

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
      summary = @media.caption.presence.presence ||
        text.to_s.squish.truncate(220).presence ||
        "#{@media.kind_label} guardado desde Telegram."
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
