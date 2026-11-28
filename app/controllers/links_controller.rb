class LinksController < ApplicationController
  require "csv"
  PER_PAGE = 24

  before_action :set_link, only: %i[
    show edit update destroy toggle_favorite mark_read mark_unread archive unarchive
    save_notes reclassify refresh_metadata
  ]

  def index
    @page = [ params[:page].to_i, 1 ].max
    @per_page = PER_PAGE
    @sort = params[:sort]
    @view = params[:view] == "list" ? "list" : "grid"

    scope = current_user.links.includes(:tags).filtered(filter_params)
    @total_count = scope.count(:all)
    @links = scope.limit(@per_page).offset((@page - 1) * @per_page)
    @total_pages = [ (@total_count.to_f / @per_page).ceil, 1 ].max
    @tags = current_user.tags.popular
    @categories = current_user.links.where.not(category: nil).distinct.order(:category).pluck(:category)
    @status = params[:status].presence || "all"
    @active_filter_count = filter_params.reject { |key, value| value.blank? || %w[page view sort status].include?(key) }.size
  end

  def show
    @related = related_links(@link)
  end

  def new
    @link = current_user.links.new(url: params[:url])
    @recent = current_user.links.recent.limit(4)
  end

  def create
    url = enriched_link_from_params
    if url.blank?
      @link = current_user.links.new(url: params[:link]&.dig(:url) || params[:url])
      @link.valid?
      flash.now[:alert] = "Pega una URL válida para empezar."
      render :new, status: :unprocessable_entity
      return
    end

    @link = current_user.links.find_or_initialize_by(canonical_url: UrlNormalizer.call(url))
    if @link.persisted?
      redirect_to @link, notice: "Ya tenías este enlace en tu biblioteca."
      return
    end

    @link.url = url
    if @link.save
      LinkEnrichmentJob.perform_later(@link.id)
      redirect_to @link, notice: "Enlace guardado. Lo estamos clasificando…"
    else
      flash.now[:alert] = @link.errors.full_messages.to_sentence
      render :new, status: :unprocessable_entity
    end
  rescue ActiveRecord::RecordNotUnique
    @link = current_user.links.find_by!(canonical_url: UrlNormalizer.call(url))
    redirect_to @link, notice: "Ya tenías este enlace en tu biblioteca."
  end

  def edit
  end

  def update
    tag_list = params.dig(:link, :tag_list)
    if @link.update(link_params)
      @link.apply_tags!(tag_list.split(",")) if tag_list
      respond_to do |format|
        format.html { redirect_to @link, notice: "Cambios guardados." }
        format.turbo_stream do
          render turbo_stream: [
            turbo_stream.replace(@link, partial: "links/card", locals: { link: @link }),
            turbo_stream.replace([ @link, :meta ], partial: "links/detail_meta", locals: { link: @link }),
            turbo_stream.replace([ @link, :detail ], partial: "links/detail_header", locals: { link: @link })
          ]
        end
      end
    else
      respond_to do |format|
        format.html { render :edit, status: :unprocessable_entity }
        format.turbo_stream { head :unprocessable_entity }
      end
    end
  end

  def destroy
    @link.destroy
    respond_to do |format|
      format.turbo_stream { render turbo_stream: turbo_stream.remove(@link) }
      format.html { redirect_to library_path, notice: "Enlace eliminado." }
    end
  end

  def toggle_favorite
    @link.toggle_favorite!
    broadcast_link_update
    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: [
          turbo_stream.replace(@link, partial: "links/card", locals: { link: @link }),
          turbo_stream.replace([ @link, :favorite ], partial: "links/favorite_button", locals: { link: @link }),
          turbo_stream.replace([ @link, :detail ], partial: "links/detail_header", locals: { link: @link }),
          turbo_stream.replace([ @link, :meta ], partial: "links/detail_meta", locals: { link: @link })
        ]
      end
      format.html { redirect_back fallback_location: @link }
    end
  end

  def mark_read
    @link.mark_read!(true)
    broadcast_link_update
    respond_to do |format|
      format.turbo_stream { render_link_refresh }
      format.html { redirect_back fallback_location: @link, notice: "Marcado como leído." }
    end
  end

  def mark_unread
    @link.mark_read!(false)
    broadcast_link_update
    respond_to do |format|
      format.turbo_stream { render_link_refresh }
      format.html { redirect_back fallback_location: @link, notice: "Marcado como sin leer." }
    end
  end

  def archive
    @link.archive!
    broadcast_link_update
    respond_to do |format|
      format.turbo_stream { render_link_refresh(remove: params[:remove] == "true") }
      format.html { redirect_back fallback_location: library_path, notice: "Enlace archivado." }
    end
  end

  def unarchive
    @link.unarchive!
    broadcast_link_update
    respond_to do |format|
      format.turbo_stream { render_link_refresh }
      format.html { redirect_back fallback_location: archive_path, notice: "Enlace restaurado." }
    end
  end

  def save_notes
    @link.update!(notes: params.dig(:link, :notes).to_s)
    respond_to do |format|
      format.turbo_stream { render turbo_stream: turbo_stream.replace("notes_status_#{@link.id}", partial: "links/notes_status", locals: { link: @link }) }
      format.html { head :ok }
      format.json { render json: { saved_at: Time.current.iso8601 } }
    end
  end

  def reclassify
    LinkEnrichmentJob.perform_later(@link.id, true)
    respond_to do |format|
      format.turbo_stream do
        @link.update_columns(ai_status: "processing", ai_error: nil)
        render turbo_stream: turbo_stream.replace([ @link, :ai_panel ], partial: "links/ai_panel", locals: { link: @link })
      end
      format.html { redirect_to @link, notice: "Volviendo a analizar el enlace con IA…" }
    end
  end

  def refresh_metadata
    LinkEnrichmentJob.perform_later(@link.id, true)
    redirect_to @link, notice: "Actualizando metadatos…"
  end

  private
    def set_link
      @link = current_user.links.find(params[:id])
    end

    def link_params
      params.require(:link).permit(:title, :description, :notes, :category, :status, :content_type, :favorite)
    end

    def filter_params
      params.permit(:q, :status, :type, :category, :tag, :sort).to_h
    end

    def related_links(link)
      scope = current_user.links.active.where.not(id: link.id)
      if link.tags.any?
        scope.joins(:tags).where(tags: { id: link.tags.select(:id) }).distinct.limit(3)
      else
        scope.where(category: link.category).or(scope.where(domain: link.domain)).limit(3)
      end
    end

    def broadcast_link_update
      Turbo::StreamsChannel.broadcast_replace_to(
        [ current_user, :links ],
        target: ActionView::RecordIdentifier.dom_id(@link),
        partial: "links/card",
        locals: { link: @link }
      )
    end

    def render_link_refresh(remove: false)
      streams = []
      streams << turbo_stream.remove(@link) if remove
      unless remove
        streams << turbo_stream.replace(@link, partial: "links/card", locals: { link: @link })
      end
      streams << turbo_stream.replace([ @link, :favorite ], partial: "links/favorite_button", locals: { link: @link })
      streams << turbo_stream.replace([ @link, :detail ], partial: "links/detail_header", locals: { link: @link })
      streams << turbo_stream.replace([ @link, :meta ], partial: "links/detail_meta", locals: { link: @link })
      render turbo_stream: streams
    end
end
