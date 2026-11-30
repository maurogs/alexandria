require "test_helper"

class MediaItemTest < ActiveSupport::TestCase
  setup { @user = users(:one) }

  test "sets size and kind from the file" do
    media = @user.media_items.create!(filename: "nota.txt", content_type: "text/plain", file_data: "hola")
    assert_equal "document", media.kind
    assert_equal 4, media.byte_size
    assert_equal "4 Bytes", media.size_label
  end

  test "rejects oversized files" do
    media = @user.media_items.new(filename: "grande.pdf", content_type: "application/pdf", file_data: "x" * (MediaItem::MAX_BYTES + 1))
    assert_not media.valid?
    assert_includes media.errors[:file_data].join, "límite"
  end

  test "detects image kind from content type" do
    media = @user.media_items.create!(filename: "foto.png", content_type: "image/png", file_data: "png")
    assert_equal "image", media.kind
  end

  test "searches inside transcripts" do
    media = @user.media_items.create!(
      filename: "nota.ogg",
      content_type: "audio/ogg",
      file_data: "ogg",
      transcript: "Recuérdame comprar pan para la cena"
    )
    assert_includes MediaItem.search("comprar pan"), media
  end

  test "searches by caption and summary" do
    media = @user.media_items.create!(filename: "foto.jpg", content_type: "image/jpeg", file_data: "img", caption: "Guitarra en Madrid")
    assert_includes MediaItem.search("guitarra"), media
  end
end
