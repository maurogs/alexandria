# Rebuilds the pending Telegram reminders for an event. Sent reminders are kept
# for history; unsent ones are replaced when the date or offsets change.
class MemorySchedule
  def self.call(memory)
    new(memory).call
  end

  def initialize(memory)
    @memory = memory
  end

  def call
    @memory.memory_reminders.where(sent_at: nil).delete_all
    return [] unless @memory.kind == "event" && @memory.next_occurrence_at.present?

    now = Time.current
    @memory.reminder_offsets.filter_map do |minutes|
      remind_at = remind_at_for(minutes)
      next if remind_at <= now

      @memory.memory_reminders.create!(remind_at: remind_at)
    end
  rescue ActiveRecord::RecordInvalid => e
    Rails.logger.warn("MemorySchedule failed for ##{@memory.id}: #{e.message}")
    []
  end

  private
    def remind_at_for(minutes)
      base = @memory.next_occurrence_at
      return base + minutes.minutes unless minutes == -1440

      (base - 1.day).in_time_zone.beginning_of_day + 9.hours
    end
end
