class MemoryDraftCleanupJob < ApplicationJob
  queue_as :default

  def perform
    Memory.drafts.where("created_at < ?", 24.hours.ago).find_each do |memory|
      memory.media_item&.destroy
      memory.destroy
    end
  end
end
