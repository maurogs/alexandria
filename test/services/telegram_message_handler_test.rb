require "test_helper"

class TelegramMessageHandlerTest < ActiveSupport::TestCase
  setup do
    @user = users(:one)
    @user.update!(telegram_bot_token: "123:abc", telegram_chat_id: "999")
  end

  test "start explains how the bot works" do
    reply = Telegram::MessageHandler.call(@user, "/start")
    assert_match(/Alexandria/, reply)
    assert_match(/Envíame/i, reply)
  end

  test "captures a URL sent to the bot" do
    assert_difference -> { @user.links.count }, 1 do
      reply = Telegram::MessageHandler.call(@user, "Mira esto https://example.com/telegram")
      assert_match(/Guardado/i, reply)
    end
  end

  test "answers searches with saved links" do
    @user.links.create!(url: "https://example.com/rails", title: "Rails para todos")
    reply = Telegram::MessageHandler.call(@user, "/buscar rails")
    assert_match(/Rails para todos/, reply)
  end

  test "says when there are no results" do
    reply = Telegram::MessageHandler.call(@user, "/buscar astronomía")
    assert_match(/No he encontrado/i, reply)
  end
end
