require "test_helper"

class DeepSeekClientTest < ActiveSupport::TestCase
  test "extracts JSON from fenced responses" do
    payload = DeepSeekClient.extract_json("```json\n{\"summary\":\"Hola\"}\n```")
    assert_equal "Hola", payload["summary"]
  end

  test "extracts JSON embedded in prose" do
    payload = DeepSeekClient.extract_json("Aquí tienes: {\"tags\":[\"uno\"]} fin")
    assert_equal [ "uno" ], payload["tags"]
  end

  test "raises a friendly error when no key is configured" do
    client = DeepSeekClient.new(api_key: "")
    assert_raises(DeepSeekClient::Error) { client.chat([ { role: "user", content: "hola" } ]) }
  end
end
