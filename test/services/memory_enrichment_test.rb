require "test_helper"

class MemoryEnrichmentTest < ActiveSupport::TestCase
  setup { @user = users(:one) }

  test "applies structured AI output to an event" do
    memory = @user.memories.create!(kind: "event", title: nil, event_at: nil)
    response = DeepSeekClient::Response.new(
      content: {
        "title" => "Concierto de junio",
        "summary" => "Una entrada para un concierto en junio.",
        "body" => nil,
        "event_at" => "2027-06-12T21:00",
        "all_day" => false,
        "recurrence" => "none",
        "location_name" => "Sala X",
        "address" => nil,
        "tags" => [ "música", "concierto" ],
        "secret_label" => nil,
        "secret_username" => nil,
        "confidence" => 0.9
      },
      tokens: 40,
      model: "deepseek-chat"
    )
    client = Object.new
    client.define_singleton_method(:configured?) { true }
    client.define_singleton_method(:json) { |*, **| response }

    MemoryEnrichment.call(memory, client: client)

    memory.reload
    assert_equal "completed", memory.ai_status
    assert_equal "Concierto de junio", memory.title
    assert_equal 2027, memory.event_at.in_time_zone.year
    assert_equal %w[concierto música], memory.tags_list.sort
    assert_includes memory.ai_summary, "entrada"
  end

  test "does not send secrets to the AI" do
    memory = @user.memories.create!(kind: "secret", title: "WiFi", secret: "abc")
    client = Object.new
    client.define_singleton_method(:configured?) { true }
    client.define_singleton_method(:json) { |*, **| raise "should not be called" }

    MemoryEnrichment.call(memory, client: client)

    assert_equal "skipped", memory.reload.ai_status
  end
end

class MemorySecretPrivacyTest < ActiveSupport::TestCase
  test "a secret image is not sent to OCR or vision without permission" do
    user = users(:one)
    memory = user.memories.create!(kind: "secret", title: "WiFi", secret: "abc")
    media = user.media_items.create!(
      filename: "wifi.jpg", content_type: "image/jpeg", file_data: "fake-jpeg", memory: memory
    )
    client = Object.new
    client.define_singleton_method(:configured?) { true }
    client.define_singleton_method(:ocr) { |**| raise "OCR must not be called" }
    client.define_singleton_method(:vision) { |*, **| raise "vision must not be called" }
    client.define_singleton_method(:json) { |*, **| raise "JSON must not be called" }

    MemoryEnrichment.call(memory, client: client)

    assert_equal "skipped", memory.reload.ai_status
    assert_equal "abc", memory.secret
    assert media.reload.persisted?
  end
end
