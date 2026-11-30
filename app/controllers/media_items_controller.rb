class MediaItemsController < ApplicationController
  PER_PAGE = 24

  before_action :set_media, only: %i[show file download destroy reclassify]

  def index
    @page = [ params[:page].to_i, 1 ].max
    @kind = params[:kind].presence
    @kind = nil unless MediaItem::KINDS.include?(@kind)

    base = current_user.media_items.in_gallery
    @counts = {
      all: base.count,
      image: base.where(kind: "image").count,
      pdf: base.where(kind: "pdf").count,
      audio: base.where(kind: "audio").count,
      video: base.where(kind: "video").count,
      document: base.where(kind: "document").count
    }

    scope = base.recent
    scope = scope.where(kind: @kind) if @kind
    scope = scope.search(params[:q]) if params[:q].present?
    @total_count = scope.count
    @media_items = scope.limit(PER_PAGE).offset((@page - 1) * PER_PAGE)
    @total_pages = [ (@total_count.to_f / PER_PAGE).ceil, 1 ].max
  end

  def show; end

  def file
    disposition = params[:download].present? ? "attachment" : (@media.inline_safe? ? "inline" : "attachment")
    response.headers["Cache-Control"] = "private, max-age=31536000"
    send_data @media.file_data,
      filename: @media.filename,
      type: @media.file_type,
      disposition: disposition
  end

  def download
    send_data @media.file_data,
      filename: @media.filename,
      type: @media.file_type,
      disposition: "attachment"
  end

  def reclassify
    @media.update_columns(transcript: nil, ai_status: "pending", ai_error: nil)
    MediaEnrichmentJob.perform_later(@media.id)
    redirect_to media_item_path(@media), notice: "Reanalizando el archivo con IA…"
  end

  def destroy
    @media.destroy
    respond_to do |format|
      format.turbo_stream { render turbo_stream: turbo_stream.remove(@media) }
      format.html { redirect_to media_items_path, notice: "Archivo eliminado." }
    end
  end

  private
    def set_media
      @media = current_user.media_items.find(params[:id])
    end
end
