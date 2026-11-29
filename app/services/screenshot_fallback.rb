# When a page has no OpenGraph image, use a live screenshot as the cover.
# This keeps non-Reddit cards from falling back to a plain letter. Reddit gets
# its own branded cover because screenshotting Reddit usually hits a login wall.
class ScreenshotFallback
  BASE_URL = "https://image.thum.io/get/width/800/crop/675/allowJPG/noanimate/".freeze

  def self.url_for(link)
    return nil if link.image_url.present? || link.reddit?
    return nil if link.canonical_url.blank?

    cover_url(link.canonical_url)
  end

  def self.cover_url(canonical_url)
    "#{BASE_URL}#{canonical_url}"
  end
end
