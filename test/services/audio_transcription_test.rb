require "test_helper"

class AudioTranscriptionTest < ActiveSupport::TestCase
  FakeClient = Struct.new(:reply) do
    def transcribe(**) = reply
  end

  setup do
    @user = users(:one)
    @ogg = @user.media_items.create!(
      filename: "nota.ogg",
      content_type: "audio/ogg",
      file_data: "OggS-fake",
      metadata: { "duration" => 30 }
    )
  end

  test "transcribes an Ogg voice note" do
    result = AudioTranscription.call(@ogg, client: FakeClient.new("Hola, esto es una prueba."))

    assert result.success?
    assert_equal "Hola, esto es una prueba.", result.text
  end

  test "skips audio in an unsupported format" do
    mp3 = @user.media_items.create!(
      filename: "cancion.mp3",
      content_type: "audio/mpeg",
      file_data: "ID3-fake",
      metadata: { "duration" => 30 }
    )

    result = AudioTranscription.call(mp3, client: FakeClient.new("no debería usarse"))

    assert_not result.success?
    assert_match(/Ogg Opus o WAV/, result.error)
  end

  test "skips audio longer than two minutes" do
    long = @user.media_items.create!(
      filename: "largo.ogg",
      content_type: "audio/ogg",
      file_data: "OggS-fake",
      metadata: { "duration" => 121 }
    )

    result = AudioTranscription.call(long, client: FakeClient.new("no debería usarse"))

    assert_not result.success?
    assert_match(/120 segundos/, result.error)
  end
end
