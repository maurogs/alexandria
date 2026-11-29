require "cgi"

# Builds a human-readable fallback title when a site blocks metadata fetching
# (Reddit is the usual suspect) or when the importer only has the URL.
class TitleFromUrl
  def self.call(url)
    new(url).call
  end

  def initialize(url)
    @url = UrlNormalizer.call(url)
    @uri = URI.parse(@url)
    @host = @uri.host.to_s.downcase.sub(/\Awww\./, "")
    @segments = @uri.path.to_s.split("/").reject(&:blank?)
  rescue URI::InvalidURIError
    @host = nil
    @segments = []
  end

  def call
    return nil if @host.blank?

    if reddit?
      reddit_title
    elsif @host == "github.com" && @segments.size >= 2
      humanize(@segments[1].delete_suffix(".git"))
    elsif @host.match?(/youtube\.com|youtu\.be/)
      "Vídeo de YouTube"
    else
      candidate = @segments.last.to_s
      candidate = @segments[-2].to_s if candidate.match?(/\A\d+\z/) && @segments.size > 1
      title = humanize(candidate)
      title.presence || @host
    end
  end

  private
    def reddit?
      @host == "reddit.com" || @host.end_with?(".reddit.com")
    end

    def reddit_title
      return nil unless @segments[0] == "r" && @segments[1].present?

      subreddit = "r/#{@segments[1]}"
      if @segments[2] == "comments" && @segments[4].present? && @segments[4] != "comment"
        humanize(@segments[4])
      else
        subreddit
      end
    end

    def humanize(value)
      decoded = CGI.unescape(value.to_s)
      decoded = decoded.tr("_-", " ").squeeze(" ").strip
      return nil if decoded.blank?
      decoded[0] = decoded[0].upcase
      decoded.truncate(140)
    rescue StandardError
      nil
    end
end
