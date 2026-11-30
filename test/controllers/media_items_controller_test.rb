require "test_helper"

class MediaItemsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:one)
    sign_in_as(@user)
    @media = @user.media_items.create!(
      filename: "foto.png",
      content_type: "image/png",
      file_data: "fakepng",
      caption: "Una foto de prueba"
    )
  end

  test "renders the gallery" do
    get media_items_path
    assert_response :success
    assert_select "h1", text: "Multimedia"
  end

  test "renders a media detail" do
    get media_item_path(@media)
    assert_response :success
    assert_select "h1", text: "Una foto de prueba"
  end

  test "serves an inline image" do
    get file_media_item_path(@media)
    assert_response :success
    assert_equal "image/png", response.media_type
    assert_equal "fakepng", response.body
  end

  test "serves a download as attachment" do
    get download_media_item_path(@media)
    assert_response :success
    assert_match(/attachment/, response.headers["Content-Disposition"])
  end

  test "reclassifies a media item" do
    assert_enqueued_with(job: MediaEnrichmentJob) do
      post reclassify_media_item_path(@media)
    end
    assert_redirected_to media_item_path(@media)
    assert_equal "pending", @media.reload.ai_status
  end

  test "deletes a media item" do
    assert_difference -> { @user.media_items.count }, -1 do
      delete media_item_path(@media)
    end
    assert_redirected_to media_items_path
  end
end
