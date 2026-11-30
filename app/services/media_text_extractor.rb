require "pdf-reader"
require "stringio"
require "nokogiri"

class MediaTextExtractor
  TEXT_TYPES = %w[text/plain text/markdown text/csv application/json application/xml].freeze
  TEXT_EXTENSIONS = %w[txt md markdown csv json xml log].freeze

  def self.call(media)
    new(media).call
  end

  def initialize(media)
    @media = media
  end

  def call
    case @media.kind
    when "pdf"
      extract_pdf
    when "document"
      extract_document
    else
      ""
    end
  rescue StandardError
    ""
  end

  private
    def extract_pdf
      reader = PDF::Reader.new(StringIO.new(@media.file_data.to_s))
      reader.pages.map(&:text).join("\n\n").squish.truncate(12_000)
    rescue StandardError
      ""
    end

    def extract_document
      extension = File.extname(@media.filename.to_s).delete_prefix(".").downcase
      return "" unless TEXT_TYPES.include?(@media.content_type.to_s) || TEXT_EXTENSIONS.include?(extension)

      text = @media.file_data.to_s.dup.force_encoding("UTF-8").scrub
      text = Nokogiri::HTML(text).text.squish if @media.content_type.to_s.include?("html")
      text.squish.truncate(12_000)
    end
end
