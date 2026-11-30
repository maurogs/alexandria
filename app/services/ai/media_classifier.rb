module Ai
  class MediaClassifier
    SYSTEM_PROMPT = <<~PROMPT.freeze
      Eres el bibliotecario de Alexandria. Clasificas archivos que el dueño envía desde Telegram:
      fotos, PDFs, notas de voz, documentos y vídeos.

      Reglas:
      - Escribe en el mismo idioma del caption, la transcripción o el texto extraído.
      - No inventes lo que aparece en una foto o en un audio que no tenga transcripción: no puedes verlos.
        Si no hay caption ni texto, describe solo el tipo de archivo y su nombre de forma sobria.
      - Si hay transcripción de un audio, úsala como fuente principal del resumen y de los puntos clave.
      - No inventes datos que no estén en el caption, el nombre, la transcripción o el texto extraído.
      - El resumen debe tener 2 o 3 frases y ser útil para recordar el archivo.
      - Los key_points deben ser 2 a 4 frases breves; si no hay información, devuelve una lista vacía.
      - Los tags deben ir en español, en minúsculas, sin almohadilla y sin duplicados (2 a 6).
      - category debe ser exactamente una de: #{Link::CATEGORIES.join(", ")}.
      - language debe ser el código de idioma, por ejemplo "es" o "en".
      - title debe ser corto (máximo 100 caracteres) y descriptivo.

      Devuelve únicamente un objeto JSON:
      {
        "title": "título corto",
        "summary": "resumen de 2 a 3 frases",
        "key_points": ["punto 1", "punto 2"],
        "category": "una categoría de la lista",
        "tags": ["tag1", "tag2"],
        "language": "es"
      }
    PROMPT

    def self.call(media, text: "")
      new(media, text: text).call
    end

    def initialize(media, text: "", client: nil)
      @media = media
      @user = media.user
      @text = text.to_s
      @client = client
    end

    def call
      client = @client || DeepSeekClient.new(api_key: @user.api_key, model: @user.deepseek_model)
      raise DeepSeekClient::Error, "DeepSeek no está configurado" unless client.configured?

      response = client.json(
        [
          { role: "system", content: SYSTEM_PROMPT },
          { role: "user", content: user_prompt }
        ],
        temperature: 0.25,
        max_tokens: 1_000
      )
      apply(response.content)
      @media.update_columns(
        ai_status: "completed",
        ai_processed_at: Time.current,
        ai_error: nil,
        metadata: @media.metadata.merge("ai_tokens" => response.tokens, "ai_model" => response.model).compact
      )
      @media.reload
    rescue DeepSeekClient::Error, JSON::ParserError => e
      @media.update_columns(ai_status: "failed", ai_error: e.message.to_s.truncate(500))
      raise
    end

    private
      def user_prompt
        parts = [ "Tipo: #{@media.kind_label}", "Archivo: #{@media.filename}", "MIME: #{@media.content_type}" ]
        parts << "Caption: #{@media.caption}" if @media.caption.present?
        parts << "Transcripción o texto extraído:\n#{@text.truncate(8_000)}" if @text.present?
        parts << "No hay transcripción, texto extraído ni caption." if @text.blank? && @media.caption.blank?
        parts.join("\n\n")
      end

      def apply(data)
        title = data["title"].to_s.strip.presence || @media.caption.to_s.squish.truncate(100).presence
        tags = Array(data["tags"]).filter_map { |tag| tag.to_s.strip.downcase.delete_prefix("#").presence }.uniq.first(6)
        tags = [ @media.kind_label.downcase, "telegram" ] if tags.empty?

        @media.assign_attributes(
          title: title,
          summary: data["summary"].to_s.strip.presence || @media.summary,
          key_points: Array(data["key_points"]).filter_map { |point| point.to_s.strip.presence }.first(5),
          category: normalize_category(data["category"]),
          tags: tags,
          metadata: @media.metadata.merge("language" => data["language"].to_s.strip.presence).compact
        )
        @media.save!(validate: false)
      end

      def normalize_category(value)
        category = value.to_s.strip
        return category if Link::CATEGORIES.include?(category)
        Link::CATEGORIES.find { |candidate| candidate.casecmp?(category) } || "Otros"
      end
  end
end
