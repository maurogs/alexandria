require "test_helper"

class MediaEnrichmentTest < ActiveSupport::TestCase
  setup do
    @user = users(:one)
    @media = @user.media_items.create!(
      filename: "nota.txt",
      content_type: "text/plain",
      file_data: "Apuntes sobre acordes de guitarra y escalas pentatónicas.",
      caption: "Clase de guitarra"
    )
  end

  test "uses the local fallback when DeepSeek is not configured" do
    MediaEnrichment.call(@media)
    @media.reload
    assert_equal "skipped", @media.ai_status
    assert_equal "Clase de guitarra", @media.title
    assert_includes @media.tags, "telegram"
  end

  test "applies structured AI output" do
    response = DeepSeekClient::Response.new(
      content: {
        "title" => "Apuntes de guitarra",
        "summary" => "Una nota con acordes y escalas para practicar.",
        "key_points" => [ "Acordes", "Escalas pentatónicas" ],
        "category" => "Cultura",
        "tags" => [ "guitarra", "música" ],
        "language" => "es"
      },
      tokens: 42,
      model: "deepseek-chat"
    )
    client = Object.new
    client.define_singleton_method(:configured?) { true }
    client.define_singleton_method(:json) { |*, **| response }

    Ai::MediaClassifier.new(@media, text: MediaTextExtractor.call(@media), client: client).call

    @media.reload
    assert_equal "completed", @media.ai_status
    assert_equal "Apuntes de guitarra", @media.title
    assert_equal %w[guitarra música], @media.tags.sort
  end
end
