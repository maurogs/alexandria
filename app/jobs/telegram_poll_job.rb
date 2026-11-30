class TelegramPollJob < ApplicationJob
  queue_as :default
  queue_with_priority(-10)

  limits_concurrency to: 1, key: "telegram_poll", duration: 2.minutes

  def perform
    User.where.not(telegram_bot_token: [ nil, "" ]).find_each do |user|
      poll_for(user)
    rescue TelegramClient::Error => e
      Rails.logger.warn("Telegram poll failed for user ##{user.id}: #{e.message}")
    end
  end

  private
    def poll_for(user)
      client = TelegramClient.new(user.telegram_bot_token)
      return unless client.configured?

      updates = client.get_updates(offset: user.telegram_offset.to_i + 1, timeout: 0)
      return if updates.blank?

      updates.each do |update|
        if (callback = update["callback_query"])
          update_offset(user, update["update_id"])
          chat_id = callback.dig("message", "chat", "id").to_s
          next unless chat_id == user.telegram_chat_id

          Telegram::MemoryFlow.handle_callback(user, callback, client: client)
          next
        end

        message = update["message"]
        update_offset(user, update["update_id"])
        next if message.blank?

        chat_id = message.dig("chat", "id").to_s
        text = message["text"].to_s

        if user.telegram_chat_id.blank?
          if text.start_with?("/start")
            code = text.split(/\s+/, 2).last.to_s.strip.upcase
            if valid_pairing_code?(user, code)
              user.update_columns(telegram_chat_id: chat_id, telegram_pairing_code: SecureRandom.alphanumeric(6).upcase)
              client.send_message(chat_id, Telegram::MessageHandler.call(user, "/start", chat_id: chat_id))
            else
              client.send_message(chat_id, "Para vincular este chat, envía <code>/start CÓDIGO</code> con el código que aparece en Ajustes → Telegram.")
            end
          end
          next
        end

        next unless chat_id == user.telegram_chat_id

        handled = Telegram::MemoryFlow.handle_message(user, message, client: client, chat_id: chat_id)
        next if handled

        reply = Telegram::MediaHandler.call(user, message, client: client)
        reply ||= Telegram::MessageHandler.call(user, text, chat_id: chat_id) if text.present?
        client.send_message(chat_id, reply) if reply.present?
      end
    end

    def valid_pairing_code?(user, code)
      return false if code.blank? || user.telegram_pairing_code.blank?
      ActiveSupport::SecurityUtils.secure_compare(user.telegram_pairing_code.upcase, code)
    end

    def update_offset(user, update_id)
      return if update_id.blank?
      user.update_columns(telegram_offset: [ user.telegram_offset.to_i, update_id.to_i ].max)
    end
end
