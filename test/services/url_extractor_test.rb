require "test_helper"

class UrlExtractorTest < ActiveSupport::TestCase
  test "extracts slack mrkdwn links and strips tracking" do
    text = "Mira <https://example.com/a?utm_source=x|esto> y https://github.com/rails/rails."
    result = UrlExtractor.call(text)
    assert_equal [ "https://example.com/a", "https://github.com/rails/rails" ], result.urls
  end

  test "deduplicates canonical urls" do
    result = UrlExtractor.call("https://example.com/x?utm_source=a https://example.com/x")
    assert_equal [ "https://example.com/x" ], result.urls
  end

  test "ignores slack internal links, images and relative hrefs" do
    text = <<~TEXT
      https://foo.slack.com/archives/C123
      https://files.slack.com/files-pri/T1-F1/imagen.png
      https://cdn.example.com/photo.jpg
      <a href="https://example.com/bueno">ok</a>
      <a href="/relativo">no</a>
    TEXT
    result = UrlExtractor.call(text)
    assert_equal [ "https://example.com/bueno" ], result.urls
  end

  test "extracts hrefs and urls from json payloads" do
    json = { "messages" => [ { "text" => "Hola https://example.com/uno", "image_url" => "https://x.com/a.png" } ] }.to_json
    assert_equal [ "https://example.com/uno" ], UrlExtractor.call(json).urls
  end

  test "supports bare www links" do
    assert_equal [ "https://www.example.com/nota" ], UrlExtractor.call("www.example.com/nota").urls
  end

  test "does not invent urls from empty content" do
    assert_empty UrlExtractor.call("solo texto sin enlaces").urls
  end
end
