require "test_helper"

class SlackImporterTest < ActiveSupport::TestCase
  FakeClient = Struct.new(:messages, :replies) do
    def conversation_info(_channel)
      { "channel" => { "name" => "lecturas" } }
    end

    def conversation_history(channel:, cursor:, limit: 200)
      { "messages" => messages, "has_more" => false }
    end

    def conversation_replies(channel:, ts:, cursor:, limit: 200)
      { "messages" => replies, "has_more" => false }
    end
  end

  test "collects message text, attachments and thread replies" do
    messages = [
      {
        "text" => "Mira <https://example.com/uno|esto>",
        "reply_count" => 1,
        "ts" => "1.1",
        "attachments" => [ { "title_link" => "https://example.com/adjunto" } ]
      },
      { "text" => "Otro https://example.com/dos", "ts" => "2.2" }
    ]
    replies = [ { "text" => "Y en el hilo https://example.com/tres" } ]
    client = FakeClient.new(messages, replies)

    result = SlackImporter.call(token: "x", channel: "C0123ABC", client: client)

    assert_equal "lecturas", result.channel_name
    assert_equal 2, result.message_count
    assert_equal 1, result.thread_count
    assert_includes result.content, "https://example.com/uno"
    assert_includes result.content, "https://example.com/adjunto"
    assert_includes result.content, "https://example.com/tres"
  end

  test "parses channel ids from slack permalinks" do
    assert_equal "C0123ABC", SlackClient.channel_id("https://foo.slack.com/archives/C0123ABC/p123456")
    assert_equal "C0123ABC", SlackClient.channel_id("C0123ABC")
    assert_equal "https://example.com/C0123ABC", SlackClient.channel_id("https://example.com/C0123ABC")
  end
end
