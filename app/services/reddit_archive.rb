require "net/http"
require "json"
require "cgi"

# Reddit blocks unauthenticated requests from many networks. Arctic Shift is a
# public archive of Reddit posts that exposes the same public post metadata and
# preview image without requiring OAuth credentials.
class RedditArchive
  BASE_URL = "https://arctic-shift.photon-reddit.com".freeze

  class Error < StandardError; end

  def self.post_id(url)
    URI.parse(url.to_s).path[%r{/comments/([a-z0-9]+)}i, 1]
  rescue URI::InvalidURIError
    nil
  end

  def self.fetch(url_or_id)
    id = url_or_id.to_s.match?(%r{\A[a-z0-9]+\z}i) ? url_or_id.to_s : post_id(url_or_id)
    return nil if id.blank?

    uri = URI("#{BASE_URL}/api/posts/ids")
    uri.query = URI.encode_www_form(ids: id)
    request = Net::HTTP::Get.new(uri)
    request["User-Agent"] = "Alexandria/1.0 (personal link library)"
    request["Accept"] = "application/json"
    http = Net::HTTP.new(uri.host, uri.port)
    http.use_ssl = true
    http.open_timeout = 6
    http.read_timeout = 15
    response = http.request(request)
    raise Error, "Arctic Shift respondió #{response.code}" unless response.is_a?(Net::HTTPSuccess)

    data = JSON.parse(response.body).dig("data")
    data.is_a?(Array) ? data.first : data
  rescue JSON::ParserError
    raise Error, "Arctic Shift devolvió una respuesta ilegible"
  rescue SocketError, Timeout::Error, Errno::ECONNREFUSED, OpenSSL::SSL::SSLError => e
    raise Error, "No se pudo conectar con Arctic Shift (#{e.class})"
  end

  def self.result_from_post(data)
    return nil if data.blank?

    preview = data.dig("preview", "images", 0, "source", "url")
    thumbnail = data["thumbnail"]
    thumbnail = nil if thumbnail.to_s.match?(/\A(self|default|nsfw|spoiler)\z/i)
    linked_image = data["url"] if data["url"].to_s.match?(/\.(png|jpe?g|gif|webp)(\?|\z)/i)
    image = preview || thumbnail || linked_image
    image = CGI.unescapeHTML(image.to_s) if image.present?

    subreddit = data["subreddit"].to_s
    title = data["title"].to_s.strip.presence
    selftext = data["selftext"].to_s.strip
    flair = data["link_flair_text"].to_s.strip.presence
    description = selftext.presence || [ flair, ("r/#{subreddit}" if subreddit.present?) ].compact.join(" · ").presence
    content = selftext.presence

    MetadataFetcher::Result.new(
      title: title&.truncate(300),
      description: description&.truncate(1_500),
      image_url: image,
      favicon_url: "https://www.reddit.com/favicon.ico",
      site_name: subreddit.present? ? "Reddit · r/#{subreddit}" : "Reddit",
      author: data["author"].present? ? "u/#{data['author']}" : nil,
      published_at: data["created_utc"].present? ? Time.zone.at(data["created_utc"].to_i) : nil,
      content: content,
      content_type: "post",
      word_count: [ title, selftext ].compact.join(" ").split.length,
      language: nil,
      metadata: {
        "subreddit" => subreddit.presence,
        "score" => data["score"],
        "comments" => data["num_comments"],
        "permalink" => data["permalink"],
        "post_hint" => data["post_hint"]
      }.compact
    )
  end
end
