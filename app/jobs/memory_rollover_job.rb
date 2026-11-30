# Advances yearly events (birthdays, anniversaries) to their next occurrence.
class MemoryRolloverJob < ApplicationJob
  queue_as :default

  def perform
    Memory.active.where(kind: "event", recurrence: "yearly").find_each(&:refresh_next_occurrence!)
  end
end
