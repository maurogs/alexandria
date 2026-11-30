require "nokogiri"

# Extracts the visible text of an HTML guide and asks DeepSeek for a title,
# summary and tags. The HTML itself is never modified.
class GuideEnrichment
  SYSTEM_PROMPT = <<~PROMPT.freeze
    Eres el bibliotecario de Alexandria. Recibes el texto visible de una guía HTML
    que el dueño ha creado para recordar un proceso, una configuración o un análisis.

    Reglas:
    - Escribe en el mismo idioma de la guía.
    - No inventes pasos, datos ni conclusiones que no aparezcan en el texto.
    - El resumen debe tener 2 o 3 frases y explicar para qué sirve la guía.
    - Los tags deben ir en español, en minúsculas, sin almohadilla y sin duplicados (2 a 6).
    - title debe ser corto (máximo 100 caracteres) y descriptivo.

    Devuelve únicamente un objeto JSON:
    {
      "title": "título corto",
      "summary": "resumen de 2 a 3 frases",
      "tags": ["tag1", "tag2"]
    }
  PROMPT

  def self.call(guide)
    new(guide).call
  end

  def initialize(guide)
    @guide = guide
    @user = guide.user
  end

  def call
    @guide.update_columns(ai_status: "processing", ai_error: nil)
    text, html_title = extract
    @guide.update_columns(
      text_content: text.truncate(20_000),
      title: @guide.title.presence || html_title&.truncate(160)
    )

    if @user.deepseek_configured?
      response = client.json(
        [
          { role: "system", content: SYSTEM_PROMPT },
          { role: "user", content: user_prompt(text) }
        ],
        temperature: 0.2,
        max_tokens: 700
      )
      apply(response.content)
      @guide.update_columns(
        ai_status: "completed",
        ai_processed_at: Time.current,
        ai_error: nil,
        metadata: @guide.metadata.merge("ai_tokens" => response.tokens, "ai_model" => response.model).compact
      )
    else
      @guide.update_columns(ai_status: "skipped", ai_processed_at: Time.current, ai_error: nil)
    end

    @guide.reload
  rescue DeepSeekClient::Error => e
    @guide.update_columns(ai_status: "failed", ai_error: e.message.to_s.truncate(500))
    raise
  rescue StandardError => e
    Rails.logger.error("GuideEnrichment failed for ##{@guide.id}: #{e.class} #{e.message}")
    @guide.update_columns(ai_status: "failed", ai_error: e.message.to_s.truncate(500))
    raise
  end

  private
    def client
      @client ||= DeepSeekClient.new(api_key: @user.api_key, model: @user.deepseek_model)
    end

    def extract
      document = Nokogiri::HTML(@guide.file_data.to_s.dup.force_encoding("UTF-8"), nil, "UTF-8")
      html_title = document.at_css("title")&.text&.squish
      document.css("script, style, noscript, svg, head, template").remove
      text = document.text.to_s.squish
      [ text, html_title ]
    rescue StandardError
      [ "", nil ]
    end

    def user_prompt(text)
      [ "Archivo: #{@guide.filename}", "Texto visible de la guía:\n#{text.truncate(9_000)}" ].join("\n\n")
    end

    def apply(data)
      tags = Array(data["tags"]).filter_map { |tag| tag.to_s.strip.downcase.delete_prefix("#").presence }.uniq.first(6)
      tags = [ "guía", "html" ] if tags.empty?

      @guide.update_columns(
        title: @guide.title.presence || data["title"].to_s.strip.truncate(160).presence,
        summary: data["summary"].to_s.strip.presence || @guide.summary,
        tags: tags
      )
    end
end
