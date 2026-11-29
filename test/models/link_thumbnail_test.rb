require "test_helper"

class LinkThumbnailTest < ActiveSupport::TestCase
  setup { @user = users(:one) }

  test "falls back to a screenshot for pages without images" do
    link = @user.links.create!(url: "https://openuncensored.com/rankings")
    assert_match(%r{\Ahttps://image.thum.io/}, link.thumbnail_url)
  end

  test "rewrites old thum.io covers to the current size" do
    link = @user.links.create!(url: "https://openuncensored.com/rankings")
    link.update_columns(image_url: "https://image.thum.io/get/width/1200/crop/675/noanimate/https://openuncensored.com/rankings")
    assert_includes link.thumbnail_url, "width/800"
    assert_includes link.thumbnail_url, "allowJPG"
  end

  test "does not screenshot reddit text posts" do
    link = @user.links.create!(url: "https://www.reddit.com/r/LocalLLM/comments/1xu89se/test")
    assert_nil link.thumbnail_url
  end
end
