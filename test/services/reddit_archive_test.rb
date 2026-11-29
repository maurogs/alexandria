require "test_helper"

class RedditArchiveTest < ActiveSupport::TestCase
  test "extracts post ids from urls" do
    url = "https://www.reddit.com/r/LowEndLocalAI/comments/1y69274/inkling_2_mini/"
    assert_equal "1y69274", RedditArchive.post_id(url)
    assert_nil RedditArchive.post_id("https://example.com/no-reddit")
  end

  test "builds a metadata result with title, text and preview image" do
    data = {
      "title" => "Inkling 2 Mini running at 3136 tok/s",
      "selftext" => "A custom inference engine for local models.",
      "author" => "zyxciss",
      "subreddit" => "LowEndLocalAI",
      "created_utc" => 1_795_719_799,
      "score" => 157,
      "num_comments" => 20,
      "url" => "https://i.redd.it/image.png",
      "thumbnail" => "https://preview.redd.it/thumb.png?width=140",
      "preview" => { "images" => [ { "source" => { "url" => "https://preview.redd.it/big.png?width=1080&amp;auto=webp" } } ] },
      "link_flair_text" => "NEWS",
      "permalink" => "/r/LowEndLocalAI/comments/1y69274/inkling/"
    }

    result = RedditArchive.result_from_post(data)
    assert_equal "Inkling 2 Mini running at 3136 tok/s", result.title
    assert_equal "zyxciss", result.author.delete_prefix("u/")
    assert_equal "post", result.content_type
    assert_equal "https://preview.redd.it/big.png?width=1080&auto=webp", result.image_url
    assert_equal "LowEndLocalAI", result.metadata["subreddit"]
  end
end
