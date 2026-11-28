module Ai
  class Librarian
    Result = Struct.new(:answer, :sources, :tokens, keyword_init: true)

    SYSTEM_PROMPT = <<~PROMPT.freeze
      Eres el bibliotecario de Alexandria, la biblioteca personal de enlaces de su dueño.
      Respondes preguntas usando EXCLUSIVAMENTE los enlaces proporcionados como fuentes.
      Responde en español, de forma directa y útil. Usa Markdown sencillo (párrafos, listas y negritas).
      Cita las fuentes con su número entre corchetes, por ejemplo [1] o [2], justo después de la idea.
      Si los enlaces no contienen información suficiente, dilo con claridad y sugiere qué buscar o guardar.
      No inventes enlaces, datos ni citas. Sé conciso: máximo 250 palabras.
    PROMPT

    def self.call(user, question)
      new(user, question).call
    end

    def initialize(user, question)
      @user = user
      @question = question.to_s.strip
    end

    def call
      return nil if @question.blank?

      sources = candidates
      return Result.new(answer: no_sources_answer, sources: [], tokens: 0) if sources.empty?

      client = DeepSeekClient.new(api_key: @user.api_key, model: @user.deepseek_model)
      response = client.chat(
        [
          { role: "system", content: SYSTEM_PROMPT },
          { role: "user", content: prompt(sources) }
        ],
        temperature: 0.35,
        max_tokens: 1_200
      )
      Result.new(answer: response.content, sources: sources, tokens: response.tokens)
    end

    private
      def candidates
        search_results = @user.links.search(@question).active.limit(8).to_a
        search_results = @user.links.active.with_ai.recent.limit(8).to_a if search_results.empty?
        search_results = @user.links.active.recent.limit(8).to_a if search_results.empty?
        search_results.first(8)
      end

      def prompt(sources)
        context = sources.each_with_index.map do |link, index|
          <<~SOURCE
            [#{index + 1}] #{link.display_title}
            URL: #{link.canonical_url}
            Categoría: #{link.category} | Dominio: #{link.domain} | Tipo: #{link.content_type_label}
            Resumen: #{link.summary.presence || link.description.presence || "Sin resumen"}
            Puntos clave: #{Array(link.key_points).join(" · ").presence || "—"}
            Extracto: #{link.content.to_s.truncate(1_200).presence || "—"}
          SOURCE
        end.join("\n")

        <<~PROMPT
          Pregunta del dueño de la biblioteca: #{@question}

          Fuentes disponibles:
          #{context}

          Responde a la pregunta citando las fuentes relevantes.
        PROMPT
      end

      def no_sources_answer
        "Todavía no tengo enlaces que puedan responder a eso. Guarda algunas páginas relacionadas y vuelve a preguntarme."
      end
  end
end
