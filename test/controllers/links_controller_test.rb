require "test_helper"

class LinksControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:one)
    sign_in_as(@user)
    @link = @user.links.create!(url: "https://example.com/articulo", title: "Un artículo")
  end

  test "index renders the library" do
    get library_path
    assert_response :success
    assert_select "h1", text: "Biblioteca"
  end

  test "filters by unread status" do
    get library_path(status: "unread")
    assert_response :success
    assert_match "Sin leer", response.body
  end

  test "creates a link from a url" do
    assert_difference -> { @user.links.count }, 1 do
      post links_path, params: { link: { url: "https://example.com/otro" } }
    end
    assert_redirected_to link_path(@user.links.order(:id).last)
  end

  test "toggles favorite" do
    patch toggle_favorite_link_path(@link), as: :turbo_stream
    assert_response :success
    assert @link.reload.favorite
  end

  test "archives a link" do
    patch archive_link_path(@link), as: :turbo_stream
    assert_response :success
    assert_equal "archived", @link.reload.status
  end

  test "saves notes" do
    patch save_notes_link_path(@link), params: { link: { notes: "Una idea" } }, as: :turbo_stream
    assert_response :success
    assert_equal "Una idea", @link.reload.notes
  end

  test "requires authentication" do
    sign_out
    get library_path
    assert_redirected_to new_session_path
  end
end
