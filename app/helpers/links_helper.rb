module LinksHelper
  def domain_hue(link)
    require "zlib"
    hues = [ 28, 38, 46, 16, 92, 158, 198, 340 ]
    hues[Zlib.crc32(link.domain.to_s) % hues.length]
  end
end
