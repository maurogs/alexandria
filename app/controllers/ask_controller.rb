class AskController < ApplicationController
  def index
    @queries = current_user.queries.recent_page
    @query = @queries.first
    if @query
      ids = Array(@query.link_ids)
      @sources = current_user.links.where(id: ids).index_by(&:id).values_at(*ids).compact
    end
  end

  def create
    question = params[:question].to_s.strip
    if question.blank?
      redirect_to ask_path, alert: "Escribe una pregunta sobre tu biblioteca."
      return
    end

    unless current_user.deepseek_configured?
      redirect_to settings_path, alert: "Añade tu API key de DeepSeek para poder preguntar a tu biblioteca."
      return
    end

    @question = question
    begin
      result = Ai::Librarian.call(current_user, question)
      @query = current_user.queries.create!(
        question: question,
        answer: result&.answer,
        link_ids: Array(result&.sources).map(&:id),
        tokens_used: result&.tokens
      )
      @sources = Array(result&.sources)
      @queries = current_user.queries.recent_page

      respond_to do |format|
        format.turbo_stream
        format.html { render :index }
      end
    rescue DeepSeekClient::Error => e
      @error = e.message
      respond_to do |format|
        format.turbo_stream { render turbo_stream: turbo_stream.replace("ask_results", partial: "ask/error", locals: { error: e.message }) }
        format.html { redirect_to ask_path, alert: e.message }
      end
    end
  end
end
