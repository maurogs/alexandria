class MemoriesController < ApplicationController
  TABS = %w[upcoming notes objects places secrets].freeze
  PER_PAGE = 24

  before_action :set_memory, only: %i[show edit update destroy reveal reclassify]

  def index
    @tab = TABS.include?(params[:tab]) ? params[:tab] : "upcoming"
    @view = params[:view] == "map" ? "map" : "list"
    base = current_user.memories.active

    @counts = {
      upcoming: base.where(kind: "event").where.not(next_occurrence_at: nil).where("next_occurrence_at >= ?", Time.current.beginning_of_day).count,
      notes: base.where(kind: "note").count,
      objects: base.where(kind: "object").count,
      places: base.where(kind: "place").count,
      secrets: base.where(kind: "secret").count
    }

    scope = case @tab
    when "notes" then base.where(kind: "note").recent
    when "objects" then base.where(kind: "object").recent
    when "places" then base.where(kind: "place").recent
    when "secrets" then base.where(kind: "secret").recent
    else base.upcoming
    end

    if params[:q].present?
      scope = @tab == "secrets" ? scope.search_secrets(params[:q]) : scope.search(params[:q])
    end

    @total_count = scope.count
    @page = [ params[:page].to_i, 1 ].max
    @memories = scope.includes(:media_item, :memory_reminders).limit(PER_PAGE).offset((@page - 1) * PER_PAGE)
    @total_pages = [ (@total_count.to_f / PER_PAGE).ceil, 1 ].max

    if @tab == "upcoming" && params[:q].blank?
      @undated_events = base.where(kind: "event", next_occurrence_at: nil).recent.limit(8)
      @past_events = base.past_events.limit(8)
    end

    if @tab == "places" && @view == "map"
      @markers = base.where(kind: "place").where.not(latitude: nil, longitude: nil).map do |memory|
        {
          lat: memory.latitude.to_f,
          lng: memory.longitude.to_f,
          title: memory.display_title,
          url: memory_path(memory)
        }
      end
    end
  end

  def show
    @reminders = @memory.memory_reminders.order(:remind_at)
    @transcript = @memory.metadata.to_h["transcript"].presence
  end

  def new
    @memory = current_user.memories.new(kind: params[:kind].presence_in(Memory::KINDS) || "note")
  end

  def create
    @memory = current_user.memories.new(memory_params)
    @memory.status = "active"
    @memory.source = "web"
    apply_metadata(@memory)
    normalize_fields(@memory)

    if @memory.save
      attach_file(@memory) if params[:file].present?
      @memory.reload
      MemorySchedule.call(@memory)
      GeocodeMemoryJob.perform_later(@memory.id) if @memory.address.present? && !@memory.has_location?
      MemoryEnrichmentJob.perform_later(@memory.id)
      redirect_to memory_path(@memory), notice: "Recuerdo guardado."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit; end

  def update
    @memory.assign_attributes(memory_params)
    apply_metadata(@memory)
    normalize_fields(@memory)

    if @memory.save
      attach_file(@memory) if params[:file].present?
      @memory.media_item&.destroy if params[:remove_media] == "1"
      @memory.reload
      MemorySchedule.call(@memory)
      GeocodeMemoryJob.perform_later(@memory.id) if @memory.address.present? && !@memory.has_location?
      MemoryEnrichmentJob.perform_later(@memory.id)
      redirect_to memory_path(@memory), notice: "Recuerdo actualizado."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @memory.destroy
    redirect_to memories_path(tab: tab_for(@memory)), notice: "Recuerdo eliminado."
  end

  def reveal
    return head :not_found unless @memory.secret?

    response.headers["Cache-Control"] = "no-store"
    response.headers["X-Content-Type-Options"] = "nosniff"
    render json: {
      secret: @memory.secret.to_s,
      label: @memory.secret_label,
      username: @memory.secret_username
    }
  end

  def reclassify
    @memory.update_columns(ai_status: "pending", ai_error: nil)
    MemoryEnrichmentJob.perform_later(@memory.id)
    redirect_to memory_path(@memory), notice: "Reanalizando el recuerdo con IA…"
  end

  private
    def set_memory
      @memory = current_user.memories.find(params[:id])
    end

    def memory_params
      permitted = params.require(:memory).permit(
        :kind, :title, :body, :event_at, :all_day, :recurrence,
        :location_name, :address, :latitude, :longitude,
        :secret_label, :secret_username, :secret, :tags_text, :allow_ai
      )
      # Editing a secret without typing a new value must keep the stored one.
      permitted.delete(:secret) if action_name == "update" && permitted[:secret].blank?
      permitted
    end

    def apply_metadata(memory)
      return unless params[:memory].present?

      if params[:memory].key?(:reminder_offsets) || memory.event?
        offsets = Array(params.dig(:memory, :reminder_offsets))
          .filter_map { |value| Integer(value) rescue nil }
          .uniq
        memory.metadata = memory.metadata.merge("reminder_offsets" => offsets)
      end

      if params[:memory].key?(:allow_ai)
        memory.metadata = memory.metadata.merge("allow_ai" => params[:memory][:allow_ai].to_s == "1")
      end
    end

    def normalize_fields(memory)
      if memory.event?
        memory.event_at = memory.event_at.in_time_zone.beginning_of_day if memory.all_day && memory.event_at.present?
      else
        memory.event_at = nil
        memory.all_day = false
        memory.recurrence = "none"
      end

      unless memory.place? || memory.event? || memory.object?
        memory.location_name = nil
        memory.address = nil
        memory.latitude = memory.longitude = nil
      end

      unless memory.place? || memory.event?
        memory.address = nil
        memory.latitude = memory.longitude = nil
      end

      unless memory.secret?
        memory.secret = nil
        memory.secret_label = nil
        memory.secret_username = nil
      end
    end

    def attach_file(memory)
      file = params[:file]
      return false if file.blank?
      if file.size.to_i > MediaItem::MAX_BYTES
        flash[:alert] = "El archivo supera el límite de #{MediaItem::MAX_BYTES / 1.megabyte} MB."
        return false
      end

      memory.media_item&.destroy
      result = MediaCapture.call(
        current_user,
        data: file.read,
        content_type: file.content_type,
        filename: file.original_filename,
        source: "web",
        memory: memory,
        enqueue_enrichment: false
      )
      flash[:alert] = result.error unless result.success?
      result.success?
    end

    def tab_for(memory)
      { "event" => "upcoming", "note" => "notes", "object" => "objects", "place" => "places", "secret" => "secrets" }.fetch(memory.kind, "upcoming")
    end
end
