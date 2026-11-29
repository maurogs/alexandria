require "test_helper"

class ScreenshotFallbackTest < ActiveSupport::TestCase
  test "builds a screenshot url for pages without images" do
    link = Link.new(url: "https://openuncensored.com/rankings", canonical_url: "https://openuncensored.com/rankings")
    url = ScreenshotFallback.url_for(link)
    assert_match(%r{\Ahttps://image.thum.io/}, url)
    assert_includes url, "width/800"
    assert_includes url, "allowJPG"
    assert_includes url, "openuncensored.com/rankings"
  end

  test "does not use screenshots for reddit posts" do
    link = Link.new(url: "https://www.reddit.com/r/LocalLLM/comments/1xu89se/test", canonical_url: "https://www.reddit.com/r/LocalLLM/comments/1xu89se/test")
    assert_nil ScreenshotFallback.url_for(link)
  end

  test "keeps an existing image" do
    link = Link.new(url: "https://example.com", canonical_url: "https://example.com/", image_url: "https://example.com/og.jpg")
    assert_nil ScreenshotFallback.url_for(link)
  end
end
