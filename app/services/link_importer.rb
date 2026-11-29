# Creates links in bulk from any text source, merging a tag into duplicates.
class LinkImporter
  Result = Struct.new(:created, :duplicates, :failed, :truncated, keyword_init: true) do
    def found
      created.size + duplicates + failed
    end
  end

  def self.call(user, content:, tags: [])
    new(user, content: content, tags: tags).call
  end

  def initialize(user, content:, tags: [])
    @user = user
    @content = content
    @tags = Array(tags).filter_map { |tag| tag.to_s.strip.presence }.uniq
  end

  def call
    extracted = UrlExtractor.call(@content)
    created = []
    duplicates = 0
    failed = 0

    extracted.urls.each do |url|
      titles = extracted.titles || {}
      per_link_tags = (extracted.tags || {}).fetch(url, [])
      tags = (@tags + per_link_tags).uniq
      result = LinkCapture.call(@user, url: url, title: titles[url], tags: tags)
      if result.success?
        if result.created
          created << result.link
        else
          duplicates += 1
          result.link.add_tags!(tags) if tags.any?
          if result.link.title.blank? && titles[url].present?
            result.link.update!(title: titles[url])
          end
        end
      else
        failed += 1
      end
    end

    Result.new(created: created, duplicates: duplicates, failed: failed, truncated: extracted.truncated)
  end
end
