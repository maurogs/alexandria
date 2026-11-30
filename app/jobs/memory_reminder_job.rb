class MemoryReminderJob < ApplicationJob
  queue_as :default
  limits_concurrency to: 1, key: "memory_reminders", duration: 2.minutes

  def perform
    MemoryReminder.due.includes(:memory).find_each do |reminder|
      deliver(reminder)
    end
  end

  private
    def deliver(reminder)
      memory = reminder.memory
      return reminder.update_columns(sent_at: Time.current) if memory.nil?

      user = memory.user
      unless user.telegram_configured?
        Rails.logger.info("Reminder ##{reminder.id} skipped: Telegram not configured")
        reminder.update_columns(sent_at: Time.current)
        return
      end

      client = TelegramClient.new(user.telegram_bot_token)
      client.send_message(user.telegram_chat_id, message_for(reminder))
      reminder.update_columns(sent_at: Time.current)
    rescue TelegramClient::Error => e
      Rails.logger.warn("Reminder ##{reminder.id} failed: #{e.message}")
    end

    def message_for(reminder)
      memory = reminder.memory
      prefix = reminder.overdue? ? "⏰ <b>Recordatorio atrasado</b>" : "⏰ <b>Recordatorio</b>"
      lines = [ prefix, "<b>#{ERB::Util.html_escape(memory.display_title)}</b>" ]
      lines << ERB::Util.html_escape(memory.date_label) if memory.date_label.present?
      lines << ERB::Util.html_escape(memory.excerpt(limit: 160)) if memory.excerpt.present?
      lines << AppUrl.path("/memoria/#{memory.id}")
      lines.join("\n")
    end
end
