class LinkEnrichmentJob < ApplicationJob
  queue_as :default

  # Leave at least one worker thread free so Telegram polling never waits
  # behind long AI calls.
  limits_concurrency to: 2, key: "ai_enrichment", group: "ai_enrichment", duration: 10.minutes

  retry_on DeepSeekClient::Error, wait: 20.seconds, attempts: 2
  discard_on ActiveJob::DeserializationError

  def perform(link_id, refetch = false)
    link = Link.find_by(id: link_id)
    return if link.nil?

    LinkEnrichment.call(link, refetch: refetch)
  end
end
