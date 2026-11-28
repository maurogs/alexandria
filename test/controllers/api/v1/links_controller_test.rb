require "test_helper"

class Api::V1::LinksControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:one)
    @user.update!(api_token: "test-token-123")
    @headers = { "Authorization" => "Bearer test-token-123" }
  end

  test "rejects requests without a token" do
    post api_v1_links_path, params: { url: "https://example.com" }
    assert_response :unauthorized
  end

  test "creates a link from json" do
    assert_difference -> { @user.links.count }, 1 do
      post api_v1_links_path,
        params: { url: "https://example.com/api", tags: [ "api" ] }.to_json,
        headers: @headers.merge("Content-Type" => "application/json")
    end
    assert_response :created
    body = JSON.parse(response.body)
    assert body["created"]
    assert_equal "example.com", body.dig("link", "domain")
  end

  test "returns duplicate flag for existing link" do
    @user.links.create!(url: "https://example.com/existe")
    post api_v1_links_path,
      params: { url: "https://example.com/existe" }.to_json,
      headers: @headers.merge("Content-Type" => "application/json")
    assert_response :ok
    assert_not JSON.parse(response.body)["created"]
  end

  test "lists links with search" do
    @user.links.create!(url: "https://example.com/rails", title: "Rails moderno")
    get api_v1_links_path, params: { q: "Rails" }, headers: @headers
    assert_response :success
    assert_equal 1, JSON.parse(response.body)["total"]
  end
end
