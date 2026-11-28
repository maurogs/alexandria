class SearchController < ApplicationController
  def index
    query = params[:q].to_s.strip
    links = if query.blank?
      current_user.links.recent.limit(6)
    else
      current_user.links.search(query).recent.limit(10)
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
      end
    }
  end
end
