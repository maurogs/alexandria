# Creates links in bulk from any text source, merging a tag into duplicates.
class LinkImporter
  Result = Struct.new(:created, :duplicates, :failed, :reordered, :truncated, keyword_init: true) do
    def found
      created.size + duplicates + failed
    end
  end

  def self.call(user, content:, tags: [], reorder: false)
    new(user, content: content, tags: tags, reorder: reorder).call
  end

  def initialize(user, content:, tags: [], reorder: false)
    @user = user
    @content = content
    @tags = Array(tags).filter_map { |tag| tag.to_s.strip.presence }.uniq
    @reorder = reorder
  end

  def call
    extracted = UrlExtractor.call(@content)
    created = []
    duplicates = 0
    failed = 0
    reordered = 0

    base_time = Time.current
    titles = extracted.titles || {}

    extracted.urls.each_with_index do |url, index|
      timestamp = base_time - index.seconds
      per_link_tags = (extracted.tags || {}).fetch(url, [])
      tags = (@tags + per_link_tags).uniq
      result = LinkCapture.call(
        @user,
        url: url,
        title: titles[url],
        tags: tags,
        created_at: timestamp
      )
      if result.success?
        if result.created
          created << result.link
        else
          duplicates += 1
          result.link.add_tags!(tags) if tags.any?
          if result.link.title.blank? && titles[url].present?
            result.link.update!(title: titles[url])
          end
          if @reorder && result.link.created_at != timestamp
            result.link.update_column(:created_at, timestamp)
            reordered += 1
          end
        end
      else
        failed += 1
      end
    end

    Result.new(created: created, duplicates: duplicates, failed: failed, reordered: reordered, truncated: extracted.truncated)
  end
end
