class GuidesController < ApplicationController
  PER_PAGE = 24

  layout "guide", only: :show

  before_action :set_guide, only: %i[show preview download destroy reclassify]

  def index
    @page = [ params[:page].to_i, 1 ].max
    scope = current_user.guides.recent
    scope = scope.search(params[:q]) if params[:q].present?
    @total_count = scope.count
    @guides = scope.limit(PER_PAGE).offset((@page - 1) * PER_PAGE)
    @total_pages = [ (@total_count.to_f / PER_PAGE).ceil, 1 ].max
  end

  def new
    @guide = current_user.guides.new
  end

  def show; end

  def create
    file = params[:file]
    if file.blank?
      redirect_to new_guide_path, alert: "Elige un archivo HTML."
      return
    end

    if file.size.to_i > Guide::MAX_BYTES
      redirect_to new_guide_path, alert: "El archivo supera el límite de #{Guide::MAX_BYTES / 1.megabyte} MB."
      return
    end

    result = GuideCapture.call(
      current_user,
      data: file.read,
      filename: file.original_filename,
      content_type: file.content_type,
      source: "web",
      title: params[:title]
    )

    if result.success?
      redirect_to guide_path(result.guide), notice: "Guía guardada. La IA está preparando el resumen."
    else
      redirect_to new_guide_path, alert: result.error
    end
  end

  def preview
    response.headers["Content-Type"] = "text/html; charset=utf-8"
    response.headers["Content-Disposition"] = "inline"
    response.headers["Content-Security-Policy"] =
      "sandbox allow-scripts allow-forms allow-popups allow-modals allow-downloads; " \
      "default-src * data: blob: 'unsafe-inline' 'unsafe-eval'; frame-ancestors 'self';"
    response.headers["X-Content-Type-Options"] = "nosniff"
    response.headers["Referrer-Policy"] = "no-referrer"
    response.headers["Cache-Control"] = "private, max-age=0, must-revalidate"

    send_data @guide.file_data, type: "text/html; charset=utf-8", disposition: "inline", filename: @guide.filename
  end

  def download
    send_data @guide.file_data, filename: @guide.filename, type: "text/html", disposition: "attachment"
  end

  def reclassify
    @guide.update_columns(ai_status: "pending", ai_error: nil)
    GuideEnrichmentJob.perform_later(@guide.id)
    redirect_to guide_path(@guide), notice: "Reanalizando la guía con IA…"
  end

  def destroy
    @guide.destroy
    redirect_to guides_path, notice: "Guía eliminada."
  end

  private
    def set_guide
      @guide = current_user.guides.find(params[:id])
    end
end
