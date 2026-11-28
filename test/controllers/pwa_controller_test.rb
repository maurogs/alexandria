require "test_helper"

class PwaControllerTest < ActionDispatch::IntegrationTest
  test "manifest exposes a share target and icons" do
    get pwa_manifest_path(format: :json)
    assert_response :success
    manifest = JSON.parse(response.body)
    assert_equal "/quick_add", manifest.dig("share_target", "action")
    assert manifest["icons"].any? { |icon| icon["sizes"] == "512x512" }
  end

  test "service worker is served as javascript" do
    get pwa_service_worker_path
    assert_response :success
    assert_match(/alexandria-v1/, response.body)
  end

  test "offline page is public" do
    get offline_path
    assert_response :success
  end
end
