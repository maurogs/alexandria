class ImportsController < ApplicationController
  MAX_FILE_SIZE = 5.megabytes

  def index
    redirect_to new_import_path
  end

  def new
    @text = params[:text].to_s
    @tags = params[:tags].presence || "importado"
    @slack_channel = params[:slack_channel].presence || ENV["SLACK_CHANNEL_ID"].presence
  end

  def create
    @text = params[:text].to_s
    @tags = params[:tags].to_s
    @slack_channel = params[:slack_channel].to_s
    content = +"#{@text}\n"

    if params[:file].present? && params[:file].respond_to?(:read)
      file = params[:file]
      if file.size.to_i > MAX_FILE_SIZE
        flash.now[:alert] = "El archivo supera los 5 MB. Prueba con un export más pequeño o pega solo la conversación."
        render :new, status: :unprocessable_entity
        return
      end
      content << file.read(MAX_FILE_SIZE).to_s.scrub << "\n"
    end

    token = params[:slack_token].presence || ENV["SLACK_BOT_TOKEN"].presence
    channel = @slack_channel.presence || ENV["SLACK_CHANNEL_ID"].presence

    slack_result = nil
    if token.present? || channel.present?
      if token.to_s.start_with?("xapp-")
        flash.now[:alert] = "Ese es un App-Level Token (xapp-). Para importar necesitas el Bot User OAuth Token (xoxb-) o un User Token (xoxp-)."
        render :new, status: :unprocessable_entity
        return
      end

      if token.to_s.start_with?("xoxb-") && channel.to_s.match?(/\bD[A-Z0-9]{6,}\b/i)
        flash.now[:alert] = "Ese canal es un DM: un bot no puede leer conversaciones privadas entre personas. Para un DM necesitas un User OAuth Token (xoxp-) con el permiso im:history, o pegar el export/JSON del MCP."
        render :new, status: :unprocessable_entity
        return
      end

      if token.blank? || channel.blank?
        flash.now[:alert] = "Para importar desde Slack necesito el token del bot y el canal o su enlace."
        render :new, status: :unprocessable_entity
        return
      end

      slack_result = SlackImporter.call(
        token: token,
        channel: channel,
        include_threads: params[:include_threads] == "1"
      )
      content << slack_result.content.to_s << "\n"
    end

    if content.strip.blank?
      flash.now[:alert] = "Pega la conversación, sube un archivo o configura Slack para empezar."
      render :new, status: :unprocessable_entity
      return
    end

    tags = @tags.split(",").map(&:strip).reject(&:blank?).uniq
    tags = [ "slack" ] if tags.empty? && slack_result.present?

    result = LinkImporter.call(
      current_user,
      content: content,
      tags: tags,
      reorder: params[:reorder] == "1"
    )

    if result.found.zero?
      flash.now[:alert] = "No he encontrado ningún enlace importable. Revisa el texto o el canal de Slack."
      render :new, status: :unprocessable_entity
      return
    end

    notice = "Importación terminada: #{result.created.size} nuevos, #{result.duplicates} ya estaban en tu biblioteca"
    notice += " y #{result.failed} no se pudieron guardar" if result.failed.positive?
    notice += "."
    notice += " #{result.reordered} enlaces reordenados según el archivo." if result.reordered.positive?
    notice += " Se procesaron solo los primeros #{UrlExtractor::MAX_URLS} enlaces." if result.truncated
    if slack_result.present?
      notice += " Slack: #{slack_result.message_count} mensajes y #{slack_result.thread_count} hilos revisados."
    end

    if tags.any?
      tag = Tag.find_or_create_for(current_user, tags.first)
      redirect_to library_path(tag: tag.slug), notice: notice
    else
      redirect_to library_path, notice: notice
    end
  rescue SlackClient::Error => e
    flash.now[:alert] = e.message
    render :new, status: :unprocessable_entity
  end
end
