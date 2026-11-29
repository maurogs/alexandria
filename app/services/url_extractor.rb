require "nokogiri"
require "json"
require "cgi"

# Pulls external URLs out of Slack exports, copied conversations, HTML files,
# JSON payloads or plain lists of links. It is deliberately conservative:
# deduplicates, drops Slack-internal links and common image/CDN noise.
class UrlExtractor
  MAX_URLS = 1_000
  SLACK_HOSTS = %w[slack.com slack-edge.com slack-imgs.com slack-redir.net].freeze
  IMAGE_EXTENSIONS = %w[png jpg jpeg gif webp svg ico bmp avif].freeze

  Result = Struct.new(:urls, :titles, :tags, :truncated, keyword_init: true)

  def self.call(content)
    new(content).call
  end

  def initialize(content)
    @content = content.to_s
  end

  def call
    @titles = {}
    @tags = {}
    raw = []
    if html?
      entries = html_entries(@content)
      raw.concat(entries.map(&:first))
      entries.each do |href, title, tags|
        normalized = normalize(href)
        next if normalized.blank?
        @titles[normalized] ||= title if title.present?
        @tags[normalized] = (@tags[normalized] || []).concat(tags).uniq if tags.any?
      end
    end
    raw.concat(extract_from_json(@content)) if json?
    raw.concat(extract_from_text(@content))
    raw.concat(extract_bare_www(@content))

    urls = raw.filter_map { |url| normalize(url) }.uniq
    truncated = urls.length > MAX_URLS
    Result.new(
      urls: urls.first(MAX_URLS),
      titles: @titles.slice(*urls),
      tags: @tags.slice(*urls),
      truncated: truncated
    )
  end

  private
    def html?
      @content.match?(/<a\s[^>]*href=/i) || @content.match?(/<html[\s>]/i)
    end

    def json?
      stripped = @content.lstrip
      stripped.start_with?("{", "[")
    end

    def html_entries(content)
      doc = Nokogiri::HTML(content)
      doc.css("a[href]").filter_map do |node|
        href = node["href"].to_s.strip
        next unless href.match?(%r{\Ahttps?://}i)

        tags = node["tags"].to_s.split(",").filter_map { |tag| tag.strip.presence }
        [ href, node.text.to_s.squish.presence, tags ]
      end
    rescue StandardError
      []
    end

    def extract_from_json(content)
      data = JSON.parse(content)
      collect_strings(data)
    rescue JSON::ParserError
      []
    end

    def collect_strings(value, bucket = [])
      case value
      when String
        bucket << value if value.match?(%r{https?://|www\.}i)
      when Hash
        value.each_value { |child| collect_strings(child, bucket) }
      when Array
        value.each { |child| collect_strings(child, bucket) }
      end
      bucket
    end

    def extract_from_text(content)
      content.scan(%r{https?://[^\s<>"'\]\[{}|]+}i)
    end

    def extract_bare_www(content)
      content.scan(/(?<![\w@.])www\.[^\s<>"'\]\[{}|]+/i)
    end

    def normalize(raw)
      value = CGI.unescapeHTML(raw.to_s.strip)
      value = value.sub(/\A<+/, "").sub(/>+\z/, "")
      value = value.split("|").first if value.include?("|")
      value = value.sub(/[.,;:!?]+\z/, "")
      value = value.chop if value.end_with?(")") && !value.include?("(")
      return nil if value.blank?
      value = "https://#{value}" if value.match?(%r{\Awww\.}i)

      uri = URI.parse(UrlNormalizer.call(value))
      return nil unless uri.is_a?(URI::HTTP) && uri.host.present?

      host = uri.host.downcase.sub(/\Awww\./, "")
      return nil if SLACK_HOSTS.any? { |slack_host| host == slack_host || host.end_with?(".#{slack_host}") }
      return nil if host == "localhost" || host.match?(/\A\d+\.\d+\.\d+\.\d+\z/)
      return nil if host.match?(/(?:\A|\.)(?:local|internal)\z/) ||
                    host.include?("127.0.0.1") ||
                    host.end_with?(".sslip.io", ".nip.io", ".myunraid.net")

      if host == "slack-redir.net"
        target = URI.decode_www_form(uri.query.to_s).to_h["url"]
        return target.present? ? normalize(target) : nil
      end

      return nil if image?(uri.path)
      uri.to_s
    rescue URI::InvalidURIError
      nil
    end

    def image?(path)
      extension = File.extname(path.to_s).delete_prefix(".").downcase
      IMAGE_EXTENSIONS.include?(extension)
    end
end
