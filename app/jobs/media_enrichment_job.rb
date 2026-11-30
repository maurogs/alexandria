class MediaEnrichmentJob < ApplicationJob
  queue_as :default

  # Share the AI budget with LinkEnrichmentJob so one free thread remains
  # for Telegram polling.
  limits_concurrency to: 2, key: "ai_enrichment", group: "ai_enrichment", duration: 10.minutes

  retry_on DeepSeekClient::Error, wait: 20.seconds, attempts: 2
  discard_on ActiveJob::DeserializationError

  def perform(media_item_id)
    media = MediaItem.find_by(id: media_item_id)
    return if media.nil?

    MediaEnrichment.call(media)
  end
end
