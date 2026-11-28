class TelegramController < ApplicationController
  allow_unauthenticated_access
  skip_before_action :verify_authenticity_token

  def webhook
    secret = ENV["TELEGRAM_WEBHOOK_SECRET"].presence
    if secret.present? && request.headers["X-Telegram-Bot-Api-Secret-Token"] != secret
      head :unauthorized
      return
    end

    message = params.dig(:message) || params.dig(:edited_message)
    if message.present?
      chat_id = message.dig(:chat, :id).to_s
      user = User.where.not(telegram_bot_token: [ nil, "" ]).find { |candidate| candidate.telegram_chat_id.to_s == chat_id }
      if user
        reply = Telegram::MessageHandler.call(user, message[:text].to_s, chat_id: chat_id)
        TelegramClient.new(user.telegram_bot_token).send_message(chat_id, reply) if reply.present?
      end
    end

    head :ok
  rescue TelegramClient::Error => e
    Rails.logger.warn("Telegram webhook error: #{e.message}")
    head :ok
  end
end
