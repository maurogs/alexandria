require "test_helper"

class TelegramMediaHandlerTest < ActiveSupport::TestCase
  FakeClient = Struct.new(:data) do
    def get_file(_file_id) = { "file_path" => "photos/file.jpg" }
    def download_file(_path) = data
  end

  setup { @user = users(:one) }

  test "stores a photo sent to the bot" do
    message = {
      "message_id" => 10,
      "photo" => [ { "file_id" => "small", "width" => 100, "height" => 100, "file_size" => 1000 },
                   { "file_id" => "large", "width" => 800, "height" => 600, "file_size" => 5000 } ],
      "caption" => "Mi guitarra nueva"
    }

    assert_difference -> { @user.media_items.count }, 1 do
      reply = Telegram::MediaHandler.call(@user, message, client: FakeClient.new("jpeg-bytes"))
      assert_match(/Guardado/, reply)
    end

    media = @user.media_items.last
    assert_equal "image", media.kind
    assert_equal "Mi guitarra nueva", media.caption
  end

  test "ignores a message without media" do
    assert_nil Telegram::MediaHandler.call(@user, { "text" => "hola" }, client: FakeClient.new(""))
  end
end
