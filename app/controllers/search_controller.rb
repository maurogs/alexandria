class SearchController < ApplicationController
  def index
    query = params[:q].to_s.strip

    links = if query.blank?
      current_user.links.recent.limit(6)
    else
      current_user.links.search(query).recent.limit(8)
    end

    memories = if query.blank?
      current_user.memories.active.where.not(kind: "secret").recent.limit(4)
    else
      current_user.memories.active.search(query).recent.limit(6)
    end

    guides = if query.blank?
      current_user.guides.recent.limit(3)
    else
      current_user.guides.search(query).recent.limit(4)
    end

    render json: {
      query: query,
      results: links.map do |link|
        {
          id: link.id,
          title: link.display_title,
          domain: link.domain,
          category: link.category,
          type: link.content_type,
          type_label: link.content_type_label,
          thumbnail: link.thumbnail_url,
          url: link_path(link),
          external_url: link.canonical_url,
          favorite: link.favorite,
          excerpt: link.excerpt(limit: 110)
        }
      end,
      memories: memories.map do |memory|
        {
          id: memory.id,
          title: memory.display_title,
          kind: memory.kind,
          kind_label: memory.kind_label,
          date_label: memory.date_label,
          excerpt: memory.excerpt(limit: 90),
          url: memory_path(memory)
        }
      end,
      guides: guides.map do |guide|
        {
          id: guide.id,
          title: guide.display_title,
          excerpt: guide.excerpt(limit: 90),
          size: guide.size_label,
          url: guide_path(guide)
        }
      end
    }
  end
end
