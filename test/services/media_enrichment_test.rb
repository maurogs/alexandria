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

  test "transcribes audio and uses the transcript for classification" do
    media = @user.media_items.create!(
      filename: "nota.ogg",
      content_type: "audio/ogg",
      file_data: "OggS-fake",
      metadata: { "duration" => 14 }
    )
    response = DeepSeekClient::Response.new(
      content: {
        "title" => "Recordatorio de la cena",
        "summary" => "Una nota para comprar pan y quedar a las nueve.",
        "key_points" => [ "Comprar pan", "Quedar a las nueve" ],
        "category" => "Personal",
        "tags" => [ "recordatorio", "cena" ],
        "language" => "es"
      },
      tokens: 31,
      model: "deepseek-chat"
    )
    client = Object.new
    client.define_singleton_method(:configured?) { true }
    client.define_singleton_method(:transcribe) { |**| "Recuérdame comprar pan y quedar a las nueve." }
    client.define_singleton_method(:json) { |*, **| response }

    MediaEnrichment.call(media, client: client)

    media.reload
    assert_equal "Recuérdame comprar pan y quedar a las nueve.", media.transcript
    assert_equal "completed", media.ai_status
    assert_equal "Recordatorio de la cena", media.title
  end

  test "records a transcription error without failing the classification" do
    media = @user.media_items.create!(
      filename: "largo.ogg",
      content_type: "audio/ogg",
      file_data: "OggS-fake",
      metadata: { "duration" => 400 }
    )
    client = Object.new
    client.define_singleton_method(:configured?) { false }

    MediaEnrichment.call(media, client: client)

    media.reload
    assert_nil media.transcript
    assert_match(/120 segundos/, media.metadata["transcription_error"])
    assert_equal "skipped", media.ai_status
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
