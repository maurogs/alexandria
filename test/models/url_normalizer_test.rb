require "test_helper"

class UrlNormalizerTest < ActiveSupport::TestCase
  test "adds https scheme" do
    assert_equal "https://example.com/a", UrlNormalizer.call("example.com/a")
  end

  test "removes tracking parameters and fragments" do
    normalized = UrlNormalizer.call("https://example.com/post?utm_source=x&id=4&fbclid=abc#section")
    assert_equal "https://example.com/post?id=4", normalized
  end

  test "canonicalizes youtube variants" do
    assert_equal "https://www.youtube.com/watch?v=abc123", UrlNormalizer.call("https://youtu.be/abc123?t=42")
    assert UrlNormalizer.youtube?("https://www.youtube.com/shorts/xyz")
    assert_equal "xyz", UrlNormalizer.youtube_id("https://youtube.com/shorts/xyz")
  end

  test "humanizes url for display" do
    assert_equal "example.com/uno", UrlNormalizer.humanize_url("https://www.example.com/uno/")
  end
end
