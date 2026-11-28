module Ai
  class Classifier
    SYSTEM_PROMPT = <<~PROMPT.freeze
      Eres el bibliotecario experto de Alexandria, una biblioteca personal de enlaces.
      Analizas una página web y devuelves metadatos útiles y precisos en formato JSON.

      Reglas:
      - Escribe el resumen y los puntos clave en el mismo idioma que el contenido original.
      - Los tags deben ir en español, en minúsculas, sin almohadilla y sin duplicados (3 a 6).
      - La categoría debe ser EXACTAMENTE una de esta lista: #{Link::CATEGORIES.join(", ")}.
      - No inventes datos que no aparezcan en el contenido. Si algo es incierto, omítelo.
      - El resumen debe ser claro, concreto y de 2 a 3 frases (máximo 400 caracteres).
      - Los puntos clave deben ser 3 a 5 ideas accionables o datos relevantes, cada una de una frase.
      - reading_time_minutes es una estimación realista de lectura en minutos (entero, mínimo 1).
      - content_type debe ser uno de: #{Link::CONTENT_TYPES.join(", ")}.
      - difficulty debe ser principiante, intermedio o avanzado.
      - sentiment debe ser positivo, neutral o crítico.

      Devuelve ÚNICAMENTE un objeto JSON con estas claves:
      {
        "title": "título limpio, sin el nombre del sitio",
        "summary": "resumen de 2 a 3 frases",
        "key_points": ["punto 1", "punto 2", "punto 3"],
        "category": "una categoría de la lista",
        "tags": ["tag1", "tag2", "tag3"],
        "content_type": "article",
        "reading_time_minutes": 6,
        "difficulty": "intermedio",
        "sentiment": "neutral",
        "language": "es",
        "author": "nombre del autor si aparece"
      }
    PROMPT

    def self.call(link)
      new(link).call
    end

    def initialize(link, client: nil)
      @link = link
      @user = link.user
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
        max_tokens: 1_200
      )
      data = response.content
      apply(data)
      @link.update_columns(
        ai_status: "completed",
        ai_processed_at: Time.current,
        ai_error: nil,
        metadata: @link.metadata.merge("ai_tokens" => response.tokens, "ai_model" => response.model).compact
      )
      @link.reload
    rescue DeepSeekClient::Error, JSON::ParserError => e
      @link.update_columns(ai_status: "failed", ai_error: e.message.to_s.truncate(500))
      raise
    end

    private
      def user_prompt
        parts = []
        parts << "URL: #{@link.canonical_url}"
        parts << "Dominio: #{@link.domain}"
        parts << "Tipo detectado: #{@link.content_type}"
        parts << "Título: #{@link.title}" if @link.title.present?
        parts << "Autor: #{@link.author}" if @link.author.present?
        parts << "Sitio: #{@link.site_name}" if @link.site_name.present?
        parts << "Descripción: #{@link.description}" if @link.description.present?
        parts << "Texto del contenido:\n#{@link.content.to_s.truncate(8_000)}" if @link.content.present?
        parts.join("\n\n")
      end

      def apply(data)
        tags = Array(data["tags"]).filter_map { |tag| tag.to_s.strip.downcase.delete_prefix("#").presence }.uniq.first(6)
        tags = HeuristicClassifier.new(@link).suggested_tags if tags.empty?

        attributes = {
          summary: data["summary"].to_s.strip.presence || @link.summary,
          key_points: Array(data["key_points"]).filter_map { |point| point.to_s.strip.presence }.first(5),
          category: normalize_category(data["category"]),
          content_type: normalize_type(data["content_type"]),
          reading_time: data["reading_time_minutes"].to_i.positive? ? data["reading_time_minutes"].to_i : @link.reading_time,
          difficulty: normalize_difficulty(data["difficulty"]),
          sentiment: normalize_sentiment(data["sentiment"]),
          language: data["language"].to_s.strip.first(8).presence || @link.language,
          author: data["author"].to_s.strip.presence || @link.author
        }

        if @link.title.blank? && data["title"].present?
          attributes[:title] = data["title"].to_s.strip.truncate(300)
        end

        @link.assign_attributes(attributes.compact)
        @link.save!(validate: false)
        @link.apply_tags!(tags)
      end

      def normalize_category(value)
        value = value.to_s.strip
        return value if Link::CATEGORIES.include?(value)
        Link::CATEGORIES.find { |category| category.casecmp?(value) } || "Otros"
      end

      def normalize_type(value)
        type = value.to_s.strip
        Link::CONTENT_TYPES.include?(type) ? type : @link.content_type
      end

      def normalize_difficulty(value)
        %w[principiante intermedio avanzado].include?(value.to_s.strip) ? value.to_s.strip : "intermedio"
      end

      def normalize_sentiment(value)
        %w[positivo neutral crítico].include?(value.to_s.strip) ? value.to_s.strip : "neutral"
      end
  end
end
