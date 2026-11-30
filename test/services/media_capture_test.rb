require "test_helper"

class MediaCaptureTest < ActiveSupport::TestCase
  setup { @user = users(:one) }

  test "creates a media item and enqueues classification" do
    assert_difference -> { @user.media_items.count }, 1 do
      assert_enqueued_with(job: MediaEnrichmentJob) do
        result = MediaCapture.call(
          @user,
          data: "fake image bytes",
          content_type: "image/jpeg",
          filename: "guitarra.jpg",
          caption: "Mi guitarra"
        )
        assert result.success?
        assert result.created
      end
    end

    media = @user.media_items.order(:id).last
    assert_equal "image", media.kind
    assert_equal "Mi guitarra", media.caption
  end

  test "rejects empty or oversized data" do
    assert_not MediaCapture.call(@user, data: "", content_type: "image/jpeg", filename: "x.jpg").success?
    huge = "x" * (MediaItem::MAX_BYTES + 1)
    assert_not MediaCapture.call(@user, data: huge, content_type: "application/pdf", filename: "x.pdf").success?
  end
end
