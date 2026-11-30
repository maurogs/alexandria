require "test_helper"

class TelegramMemoryFlowTest < ActiveSupport::TestCase
  class FakeClient
    attr_reader :messages

    def initialize
      @messages = []
    end

    def get_file(_file_id) = { "file_path" => "voice.ogg" }
    def download_file(_path) = "OggS-fake"
    def send_message(chat_id, text, reply_markup: nil, **_options)
      @messages << { chat_id: chat_id, text: text, reply_markup: reply_markup }
    end
    def answer_callback_query(_id, text: nil); end
  end

  setup do
    @user = users(:one)
    @user.update_columns(telegram_chat_id: "123")
    @client = FakeClient.new
  end

  test "turns a voice note into a draft and asks for its type" do
    message = { "message_id" => 99, "chat" => { "id" => 123 }, "voice" => { "file_id" => "v1", "duration" => 10, "mime_type" => "audio/ogg" } }

    assert_difference -> { @user.memories.count }, 1 do
      assert_difference -> { @user.media_items.count }, 1 do
        assert Telegram::MemoryFlow.handle_message(@user, message, client: @client, chat_id: "123")
      end
    end

    memory = @user.memories.last
    assert_equal "draft", memory.status
    assert_equal memory.id, memory.media_item.memory_id
    assert @client.messages.last[:reply_markup].present?
  end

  test "solo multimedia keeps the file in the gallery" do
    message = { "message_id" => 102, "chat" => { "id" => 123 }, "voice" => { "file_id" => "v1", "duration" => 10, "mime_type" => "audio/ogg" } }
    Telegram::MemoryFlow.handle_message(@user, message, client: @client, chat_id: "123")
    memory = @user.memories.last
    media = memory.media_item

    callback = { "id" => "cb2", "data" => "mem:x:#{memory.id}", "message" => { "chat" => { "id" => 123 } } }
    assert Telegram::MemoryFlow.handle_callback(@user, callback, client: @client)

    assert_not Memory.exists?(memory.id)
    assert MediaItem.exists?(media.id)
    assert_nil media.reload.memory_id
  end

  test "fills the date after choosing event" do
    message = { "message_id" => 100, "chat" => { "id" => 123 }, "voice" => { "file_id" => "v1", "duration" => 10, "mime_type" => "audio/ogg" } }
    Telegram::MemoryFlow.handle_message(@user, message, client: @client, chat_id: "123")
    memory = @user.memories.last

    callback = { "id" => "cb1", "data" => "mem:k:event:#{memory.id}", "message" => { "chat" => { "id" => 123 } } }
    assert Telegram::MemoryFlow.handle_callback(@user, callback, client: @client)
    assert_equal "event", memory.reload.kind

    assert Telegram::MemoryFlow.handle_message(@user, { "message_id" => 101, "chat" => { "id" => 123 }, "text" => "12/06/2027 21:00" }, client: @client, chat_id: "123")
    assert_equal 2027, memory.reload.event_at.in_time_zone.year
    assert_nil memory.awaiting
  end
end
