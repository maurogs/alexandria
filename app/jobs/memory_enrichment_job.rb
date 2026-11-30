class MemoryEnrichmentJob < ApplicationJob
  queue_as :default

  limits_concurrency to: 2, key: "ai_enrichment", group: "ai_enrichment", duration: 10.minutes
  retry_on DeepSeekClient::Error, wait: 20.seconds, attempts: 2
  discard_on ActiveJob::DeserializationError

  def perform(memory_id)
    memory = Memory.find_by(id: memory_id)
    return if memory.nil?

    MemoryEnrichment.call(memory)
  end
end
