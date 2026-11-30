class GuideEnrichmentJob < ApplicationJob
  queue_as :default

  retry_on DeepSeekClient::Error, wait: 20.seconds, attempts: 2
  discard_on ActiveJob::DeserializationError

  def perform(guide_id)
    guide = Guide.find_by(id: guide_id)
    return if guide.nil?

    GuideEnrichment.call(guide)
  end
end
