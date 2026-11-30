require "nokogiri"

# Stores an HTML document (a self-contained guide) and schedules its summary.
class GuideCapture
  Result = Struct.new(:guide, :created, :error, keyword_init: true) do
    def success?
      error.nil? && guide.present?
    end
  end

  def self.call(user, data:, filename:, content_type: nil, source: "web", title: nil)
    new(user, data: data, filename: filename, content_type: content_type,
        source: source, title: title).call
  end

  def initialize(user, data:, filename:, content_type:, source:, title:)
    @user = user
    @data = data.to_s.b
    @filename = sanitize_filename(filename)
    @content_type = content_type.presence || "text/html"
    @source = source
    @title = title.to_s.strip.presence
  end

  def call
    return failure("El archivo está vacío.") if @data.empty?
    if @data.bytesize > Guide::MAX_BYTES
      return failure("El archivo supera el límite de #{Guide::MAX_BYTES / 1.megabyte} MB.")
    end
    return failure("El archivo no parece un documento HTML.") unless html_document?

    guide = @user.guides.new(
      filename: @filename,
      content_type: "text/html",
      file_data: @data,
      title: @title.presence || extracted_title,
      metadata: { "source" => @source }
    )

    if guide.save
      GuideEnrichmentJob.perform_later(guide.id)
      Result.new(guide: guide, created: true)
    else
      Result.new(guide: guide, error: guide.errors.full_messages.to_sentence, created: false)
    end
  end

  private
    def failure(message)
      Result.new(error: message, created: false)
    end

    def html_document?
      extension = File.extname(@filename).delete_prefix(".").downcase
      return true if Guide::HTML_EXTENSIONS.include?(extension) || Guide::HTML_TYPES.include?(@content_type.to_s.downcase)

      head = @data[0, 2_000].to_s.downcase
      [ "<html", "<!doctype", "<body", "<style", "<script" ].any? { |marker| head.include?(marker) }
    end

    def extracted_title
      document = Nokogiri::HTML(@data.dup.force_encoding("UTF-8"), nil, "UTF-8")
      document.at_css("title")&.text&.squish.presence ||
        document.at_css("h1")&.text&.squish&.truncate(120).presence
    rescue StandardError
      nil
    end

    def sanitize_filename(name)
      base = File.basename(name.to_s).strip
      base = "guia-#{Time.current.to_i}.html" if base.blank? || base == "."
      base = "#{base}.html" if File.extname(base).blank?
      base[0, 160]
    end
end
