require "uri"

class UrlNormalizer
  TRACKING_PARAMS = %w[
    utm_source utm_medium utm_campaign utm_term utm_content utm_id utm_name
    fbclid gclid dclid msclkid twclid igshid mc_cid mc_eid ref ref_src ref_url
    source share_id s_cid cmp_id _hsenc _hsmi mkt_tok yclid vero_conv vero_id
  ].freeze

  class << self
    def call(raw)
      input = raw.to_s.strip
      return "" if input.blank?

      input = "https://#{input}" unless input.match?(%r{\A[a-z][a-z0-9+\-.]*://}i)
      uri = URI.parse(input)
      return input unless uri.is_a?(URI::HTTP) && uri.host.present?

      uri.host = uri.host.downcase.sub(/\.\z/, "")
      uri.fragment = nil

      if youtube_id(uri.to_s)
        return "https://www.youtube.com/watch?v=#{youtube_id(uri.to_s)}"
      end

      params = URI.decode_www_form(uri.query.to_s).reject do |key, _|
        TRACKING_PARAMS.include?(key.downcase) || key.downcase.start_with?("utm_")
      end
      uri.query = params.empty? ? nil : URI.encode_www_form(params.sort_by(&:first))

      path = uri.path.to_s.sub(%r{/+\z}, "")
      uri.path = path.presence || "/"
      uri.to_s.sub(%r{\Ahttp://}i, "https://")
    rescue URI::InvalidURIError
      input
    end

    def youtube_id(url)
      uri = URI.parse(url.to_s)
      host = uri.host.to_s.downcase.sub(/\Awww\./, "")
      case host
      when "youtu.be"
        uri.path.to_s.split("/").reject(&:blank?).first
      when "youtube.com", "m.youtube.com", "music.youtube.com"
        if uri.path == "/watch"
          URI.decode_www_form(uri.query.to_s).to_h["v"]
        elsif uri.path.start_with?("/shorts/", "/embed/", "/live/", "/v/")
          uri.path.split("/")[2]
        end
      end
    rescue URI::InvalidURIError
      nil
    end

    def youtube?(url)
      youtube_id(url).present?
    end

    def humanize_url(url)
      uri = URI.parse(url.to_s)
      host = uri.host.to_s.sub(/\Awww\./, "")
      path = uri.path.to_s.sub(%r{/\z}, "")
      [ host, path ].reject(&:blank?).join("").sub(%r{\A/}, "").presence || url.to_s
    rescue URI::InvalidURIError
      url.to_s
    end

    def domain(url)
      URI.parse(url.to_s).host.to_s.sub(/\Awww\./, "")
    rescue URI::InvalidURIError
      nil
    end
  end
end
