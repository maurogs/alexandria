class QuickAddController < ApplicationController
  def new
    @url = enriched_link_from_params
    @recent = current_user.links.recent.limit(5)
  end

  def create
    url = enriched_link_from_params || params.dig(:link, :url).presence
    result = LinkCapture.call(current_user, url: url, title: params[:title])

    if result.success?
      message = result.created ? "Guardado en tu biblioteca. La IA lo está clasificando…" : "Ya tenías este enlace guardado."
      redirect_to result.created ? result.link : quick_add_done_path(link_id: result.link.id, duplicate: true), notice: message
    else
      flash.now[:alert] = result.error || "No he podido guardar ese enlace."
      @url = url
      @recent = current_user.links.recent.limit(5)
      render :new, status: :unprocessable_entity
    end
  end

  def done
    @link = current_user.links.find_by(id: params[:link_id])
    @duplicate = params[:duplicate].present?
  end
end
