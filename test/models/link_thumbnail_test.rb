require "test_helper"

class LinkThumbnailTest < ActiveSupport::TestCase
  setup { @user = users(:one) }

  test "falls back to a screenshot for pages without images" do
    link = @user.links.create!(url: "https://openuncensored.com/rankings")
    assert_match(%r{\Ahttps://image.thum.io/}, link.thumbnail_url)
  end

  test "does not screenshot reddit text posts" do
    link = @user.links.create!(url: "https://www.reddit.com/r/LocalLLM/comments/1xu89se/test")
    assert_nil link.thumbnail_url
  end
end
