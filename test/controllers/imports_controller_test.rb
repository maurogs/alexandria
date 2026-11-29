require "test_helper"

class ImportsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:one)
    sign_in_as(@user)
  end

  test "redirects /imports to the import form" do
    get imports_path
    assert_redirected_to new_import_path
  end

  test "new renders the import page" do
    get new_import_path
    assert_response :success
    assert_select "h1", text: "Importar enlaces"
  end

  test "imports urls from pasted text" do
    assert_difference -> { @user.links.count }, 2 do
      post imports_path, params: {
        text: "https://example.com/uno y https://example.com/dos",
        tags: "slack"
      }
    end

    assert_redirected_to library_path(tag: "slack")
    assert @user.tags.exists?(slug: "slack")
  end

  test "imports links from an uploaded bookmarks file" do
    file = Rack::Test::UploadedFile.new(Rails.root.join("test/fixtures/files/bookmarks.html"), "text/html")

    assert_difference -> { @user.links.count }, 2 do
      post imports_path, params: { file: file, tags: "importado" }
    end

    assert_redirected_to library_path(tag: "importado")
    assert_equal "Uno", @user.links.find_by(canonical_url: "https://example.com/uno").title
  end

  test "explains when there is nothing to import" do
    post imports_path, params: { text: "sin enlaces", tags: "slack" }
    assert_response :unprocessable_entity
    assert_match(/No he encontrado/, response.body)
  end

  test "explains that a bot token cannot read a DM" do
    post imports_path, params: {
      slack_token: "xoxb-test",
      slack_channel: "https://foo.slack.com/archives/D0123ABC",
      tags: "slack"
    }
    assert_response :unprocessable_entity
    assert_match(/DM/, response.body)
    assert_match(/xoxp-/, response.body)
  end

  test "requires authentication" do
    sign_out
    get new_import_path
    assert_redirected_to new_session_path
  end
end
