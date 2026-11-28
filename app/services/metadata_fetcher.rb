require "net/http"
require "json"
require "nokogiri"
require "resolv"
require "ipaddr"

# Fetches a URL and extracts the metadata we care about: title, description,
# OpenGraph image, author, publication date, readable text and a guessed type.
class MetadataFetcher
  MAX_REDIRECTS = 4
  MAX_BODY_BYTES = 3 * 1024 * 1024
  MAX_CONTENT_CHARS = 18_000
  USER_AGENT = "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 " \
               "(KHTML, like Gecko) Chrome/127.0 Safari/537.36 Alexandria/1.0".freeze
  PRIVATE_RANGES = %w[
    0.0.0.0/8 10.0.0.0/8 100.64.0.0/10 127.0.0.0/8 169.254.0.0/16
    172.16.0.0/12 192.0.0.0/24 192.168.0.0/16 198.18.0.0/15 224.0.0.0/4
    ::1/128 fc00::/7 fe80::/10
  ].map { |range| IPAddr.new(range) }.freeze

  Result = Struct.new(
    :title, :description, :image_url, :favicon_url, :site_name, :author,
    :published_at, :content, :content_type, :word_count, :language, :metadata,
    keyword_init: true
  )

  class FetchError < StandardError; end

  def self.call(url)
    new(url).call
  end

  def initialize(url)
    @url = UrlNormalizer.call(url)
    @uri = URI.parse(@url)
  end

  def call
    raise FetchError, "URL no válida" unless @uri.is_a?(URI::HTTP)
    raise FetchError, "El destino no es público" unless public_host?(@uri.host)

    if (id = UrlNormalizer.youtube_id(@url))
      return fetch_youtube(id)
    end
    if reddit?
      return fetch_reddit
    end

    response = get(@uri)
    result = parse_html(response.body.to_s, response, @url)
    result.content_type = detect_content_type(result) if result.content_type.blank?
    result
  rescue SocketError, Timeout::Error, Errno::ECONNREFUSED, OpenSSL::SSL::SSLError => e
    raise FetchError, "No se pudo conectar: #{e.class}"
  end

  private
    def get(uri, redirects_left = MAX_REDIRECTS)
      raise FetchError, "Demasiadas redirecciones" if redirects_left.negative?
      raise FetchError, "Redirección a un destino no público" unless public_host?(uri.host)

      http = Net::HTTP.new(uri.host, uri.port)
      http.use_ssl = uri.scheme == "https"
      http.open_timeout = 6
      http.read_timeout = 15
      request = Net::HTTP::Get.new(uri.request_uri)
      request["User-Agent"] = USER_AGENT
      request["Accept"] = "text/html,application/xhtml+xml,application/json;q=0.9,*/*;q=0.8"
      request["Accept-Language"] = "es,en;q=0.8"
      response = http.request(request)

      case response
      when Net::HTTPSuccess
        if response.body.to_s.bytesize > MAX_BODY_BYTES
          response.body = response.body.to_s.byteslice(0, MAX_BODY_BYTES)
        end
        response
      when Net::HTTPRedirection
        location = response["location"]
        raise FetchError, "Redirección sin destino" if location.blank?
        get(URI.join(uri.to_s, location), redirects_left - 1)
      else
        raise FetchError, "El sitio respondió #{response.code}"
      end
    end

    def fetch_youtube(id)
      result = Result.new(
        title: nil, description: nil,
        image_url: "https://i.ytimg.com/vi/#{id}/hqdefault.jpg",
        favicon_url: "https://www.youtube.com/favicon.ico",
        site_name: "YouTube", content_type: "video",
        metadata: { "youtube_id" => id }
      )

      begin
        oembed_uri = URI("https://www.youtube.com/oembed?url=https://www.youtube.com/watch?v=#{id}&format=json")
        body = get(oembed_uri).body
        data = JSON.parse(body)
        result.title = data["title"]
        result.author = data["author_name"]
        result.image_url = data["thumbnail_url"].presence || result.image_url
      rescue StandardError
        # oEmbed is best effort.
      end

      begin
        page = get(URI("https://www.youtube.com/watch?v=#{id}")).body
        if page =~ /"shortDescription":"((?:[^"\\]|\\.)*)"/
          description = JSON.parse(%("#{$1}")) rescue $1
          result.description = description.to_s[0, 1200]
        end
        if page =~ /"publishDate":"([^"]+)"/
          result.published_at = Time.zone.parse($1) rescue nil
        end
        if page =~ /"author":"([^"]+)"/
          result.author ||= JSON.parse(%("#{$1}")) rescue $1
        end
      rescue StandardError
        # Page scraping is best effort.
      end

      result.word_count = 0
      result.language = detect_language(result.title.to_s)
      result
    end

    def fetch_reddit
      json_uri = URI("#{@url.sub(%r{/\z}, "")}.json?raw_json=1")
      body = get(json_uri).body
      data = JSON.parse(body)
      post = data.dig("0", "data", "children", 0, "data") || data.dig("data", "children", 0, "data")
      raise FetchError, "No se pudo leer el post" if post.blank?

      image = post["preview"]&.dig("images", 0, "source", "url")&.gsub("&amp;", "&")
      image ||= post.dig("media", "oembed", "thumbnail_url")
      image = nil if image.to_s.match?(/external-preview|self|default/i)

      text = [ post["title"], post["selftext"] ].compact.join("\n\n")
      Result.new(
        title: post["title"],
        description: post["selftext"].to_s.truncate(500).presence,
        image_url: image,
        favicon_url: "https://www.reddit.com/favicon.ico",
        site_name: "Reddit",
        author: post["author"].present? ? "u/#{post['author']}" : nil,
        published_at: post["created_utc"] ? Time.zone.at(post["created_utc"]).iso8601 : nil,
        content: post["selftext"].to_s.presence,
        content_type: "post",
        word_count: text.split.length,
        language: detect_language(text),
        metadata: { "subreddit" => post["subreddit_name_prefixed"], "score" => post["score"], "comments" => post["num_comments"] }
      )
    rescue JSON::ParserError
      raise FetchError, "Reddit devolvió una respuesta inesperada"
    end

    def parse_html(html, response, final_url)
      doc = Nokogiri::HTML(html)
      base_uri = URI(final_url)
      site_name = meta(doc, "og:site_name", "application-name") || base_uri.host.sub(/\Awww\./, "")
      title = meta(doc, "og:title", "twitter:title") || doc.at_css("title")&.text.to_s.squish
      title = strip_site_suffix(title, site_name)
      description = meta(doc, "og:description", "twitter:description", nil) || meta_name(doc, "description")
      image = meta(doc, "og:image", "og:image:secure_url", "twitter:image", "twitter:image:src")
      author = meta(doc, "article:author", "author") || meta_name(doc, "author")
      published = meta(doc, "article:published_time", "datePublished", "pubdate") || meta_name(doc, "date")
      section = meta(doc, "article:section")

      json_ld = extract_json_ld(doc)
      description ||= json_ld["description"].to_s.truncate(500).presence
      image ||= image_from_json_ld(json_ld)
      author ||= author_from_json_ld(json_ld)
      published ||= json_ld["datePublished"]
      title ||= json_ld["headline"]

      favicon = favicon_href(doc, base_uri)
      content = extract_content(doc)
      words = content.split.length
      og_type = meta(doc, "og:type").to_s

      content_type =
        if og_type.start_with?("video") || final_url.match?(/youtube|vimeo|tiktok|twitch/i)
          "video"
        elsif final_url.match?(/github\.com|gitlab\.com/) && base_uri.path.count("/") <= 2
          "repo"
        elsif final_url.match?(/arxiv\.org|\.pdf(\?|\z)|nature\.com|sciencedirect/i)
          "paper"
        elsif final_url.match?(/reddit\.com|news\.ycombinator|x\.com|twitter\.com|mastodon/i)
          "post"
        elsif final_url.match?(/spotify\.com|podcasts\.apple\.com|overcast|pocketcasts/i)
          "podcast"
        else
          "article"
        end

      Result.new(
        title: title.to_s.truncate(300),
        description: description.to_s.truncate(1500).presence,
        image_url: absolute_url(image, base_uri),
        favicon_url: favicon,
        site_name: site_name.to_s.truncate(120),
        author: author.to_s.truncate(160).presence,
        published_at: parse_time(published),
        content: content.truncate(MAX_CONTENT_CHARS).presence,
        content_type: content_type,
        word_count: words,
        language: doc.at_css("html")&.[]("lang").to_s.split("-").first.presence || detect_language([ title, description ].join(" ")),
        metadata: { "og_type" => og_type, "section" => section, "final_url" => final_url }.compact
      )
    end

    def meta(doc, *names)
      names.compact.each do |name|
        node = doc.at_css(%(meta[property="#{name}"])) || doc.at_css(%(meta[name="#{name}"]))
        value = node&.[]("content").to_s.strip
        return value if value.present?
      end
      nil
    end

    def meta_name(doc, name)
      meta(doc, name)
    end

    def strip_site_suffix(title, site_name)
      return title if title.blank?
      cleaned = title.to_s.squish
      if site_name.present?
        cleaned = cleaned.sub(/\s*[|\-–—·]\s*#{Regexp.escape(site_name)}\s*\z/i, "").strip
      end
      cleaned = cleaned.sub(/\s*[|\-–—·]\s*[^|\-–—]{2,30}\z/, "").strip if cleaned.length > 70
      cleaned.presence
    end

    def extract_json_ld(doc)
      doc.css('script[type="application/ld+json"]').each do |script|
        parsed = JSON.parse(script.text) rescue next
        items = parsed.is_a?(Array) ? parsed : [ parsed ]
        items = items.flat_map { |item| item["@graph"].is_a?(Array) ? item["@graph"] : [ item ] }
        item = items.find { |candidate| candidate.is_a?(Hash) && (candidate["headline"] || candidate["name"] || candidate["datePublished"]) }
        return item if item.present?
      end
      {}
    end

    def image_from_json_ld(data)
      image = data["image"]
      image = image["url"] if image.is_a?(Hash)
      image = image.first if image.is_a?(Array)
      image
    end

    def author_from_json_ld(data)
      author = data["author"]
      author = author.first if author.is_a?(Array)
      author.is_a?(Hash) ? author["name"] : author.to_s.presence
    end

    def favicon_href(doc, base_uri)
      node = doc.at_css('link[rel~="icon"]') || doc.at_css('link[rel="shortcut icon"]') || doc.at_css('link[rel="apple-touch-icon"]')
      absolute_url(node&.[]("href"), base_uri) ||
        "https://www.google.com/s2/favicons?domain=#{base_uri.host}&sz=64"
    rescue StandardError
      nil
    end

    def extract_content(doc)
      doc.css("script, style, noscript, nav, header, footer, aside, form, svg, iframe, .newsletter, .sidebar, .comments").remove
      root = doc.at_css("article") || doc.at_css("main") || doc.at_css('[role="main"]') || doc.at_css("body")
      return "" if root.blank?

      paragraphs = root.css("p, h2, h3, li, blockquote").map { |node| node.text.squish }.reject { |text| text.length < 40 }
      text = paragraphs.join("\n\n")
      text = root.text.squish if text.length < 200
      text.squish.truncate(MAX_CONTENT_CHARS)
    end

    def absolute_url(value, base_uri)
      return nil if value.blank?
      return nil if value.start_with?("data:")
      uri = URI.join(base_uri.to_s, value.to_s)
      return nil unless uri.is_a?(URI::HTTP)
      uri.to_s
    rescue URI::InvalidURIError, ArgumentError
      nil
    end

    def parse_time(value)
      return nil if value.blank?
      Time.zone.parse(value.to_s)
    rescue ArgumentError, TypeError
      nil
    end

    def detect_content_type(result)
      url = @url
      return "video" if url.match?(/youtube|youtu\.be|vimeo|tiktok/i)
      return "post" if url.match?(/reddit|x\.com|twitter\.com/i)
      "article"
    end

    def detect_language(text)
      sample = text.to_s.downcase
      spanish = sample.scan(/\b(el|la|los|las|de|que|y|en|un|una|para|con|por|del|es|son)\b/).size
      english = sample.scan(/\b(the|and|of|to|in|is|are|for|with|that|this|on)\b/).size
      return "es" if spanish > english && spanish.positive?
      return "en" if english.positive?
      nil
    end

    def reddit?
      @uri.host.to_s.match?(/(^|\.)reddit\.com\z/i)
    end

    def public_host?(host)
      return false if host.blank?
      addresses = Resolv.getaddresses(host)
      return false if addresses.empty?
      addresses.none? { |address| PRIVATE_RANGES.any? { |range| range.include?(IPAddr.new(address)) } }
    rescue StandardError
      false
    end
end
