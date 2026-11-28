class LinkEnrichmentJob < ApplicationJob
  queue_as :default

  retry_on DeepSeekClient::Error, wait: 20.seconds, attempts: 2
  discard_on ActiveJob::DeserializationError

  def perform(link_id, refetch = false)
    link = Link.find_by(id: link_id)
    return if link.nil?

    LinkEnrichment.call(link, refetch: refetch)
  end
end
