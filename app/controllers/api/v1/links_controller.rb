class Api::V1::LinksController < Api::BaseController
  def index
    links = current_user.links.includes(:tags).filtered(params.permit(:q, :status, :type, :category, :tag, :sort))
    total = links.count(:all)
    page = [ params[:page].to_i, 1 ].max
    per_page = [ [ params[:per_page].to_i, 1 ].max, 50 ].min
    links = links.limit(per_page).offset((page - 1) * per_page)

    render json: {
      total: total,
      page: page,
      per_page: per_page,
      links: links.map { |link| serialize(link) }
    }
  end

  def show
    link = current_user.links.find_by(id: params[:id])
    if link
      render json: serialize(link, full: true)
    else
      render json: { error: "Enlace no encontrado" }, status: :not_found
    end
  end

  def create
    result = LinkCapture.call(
      current_user,
      url: params[:url] || params.dig(:link, :url),
      title: params[:title],
      notes: params[:notes],
      tags: params[:tags]
    )

    if result.success?
      render json: {
        created: result.created,
        link: serialize(result.link, full: true),
        message: result.created ? "Enlace guardado y en proceso de clasificación." : "El enlace ya estaba guardado."
      }, status: result.created ? :created : :ok
    else
      render json: { error: result.error }, status: :unprocessable_entity
    end
  end

  private
    def serialize(link, full: false)
      payload = {
        id: link.id,
        url: link.canonical_url,
        title: link.display_title,
        domain: link.domain,
        category: link.category,
        type: link.content_type,
        status: link.status,
        favorite: link.favorite,
        ai_status: link.ai_status,
        tags: link.tags.map { |tag| { name: tag.name, slug: tag.slug, color: tag.color } },
        reading_time: link.reading_minutes,
        thumbnail: link.thumbnail_url,
        summary: link.summary,
        created_at: link.created_at.iso8601
      }
      if full
        payload.merge!(
          description: link.description,
          key_points: link.key_points,
          notes: link.notes,
          author: link.author,
          language: link.language,
          difficulty: link.difficulty,
          published_at: link.published_at&.iso8601,
          site_name: link.site_name
        )
      end
      payload
    end
end
