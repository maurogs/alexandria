module Telegram
  # Turns a Telegram message into a reply and (when relevant) a new link.
  class MessageHandler
    URL_REGEX = %r{https?://[^\s<>"']+}i

    def self.call(user, text, chat_id: nil)
      new(user, text, chat_id: chat_id).call
    end

    def initialize(user, text, chat_id: nil)
      @user = user
      @text = text.to_s.strip
      @chat_id = chat_id
    end

    def call
      bind_chat if @chat_id.present? && @user.telegram_chat_id.blank?

      command, arguments = @text.split(/\s+/, 2)
      case command
      when "/start"
        start_reply
      when "/help", "/ayuda"
        help_reply
      when "/ultimos", "/últimos", "/recent"
        recent_reply
      when "/buscar", "/search"
        search_reply(arguments.to_s)
      when "/aleatorio", "/random"
        random_reply
      else
        if (url = @text[URL_REGEX])
          capture_reply(url)
        else
          search_reply(@text)
        end
      end
    end

    private
      def bind_chat
        @user.update_columns(telegram_chat_id: @chat_id.to_s)
      end

      def start_reply
        [
          "<b>Alexandria</b> conectada.",
          "Envíame un enlace, una foto, un PDF, un audio, una nota de voz o un HTML y lo guardaré.",
          "Lo clasificaré con IA y lo tendré listo en tu biblioteca, en Memoria, en Multimedia o en Guías.",
          "",
          "También puedes usar /buscar &lt;tema&gt;, /ultimos o /aleatorio."
        ].join("\n")
      end

      def help_reply
        [
          "<b>Cómo usar Alexandria</b>",
          "• Envía una URL y la guardo al instante.",
          "• Envía fotos, PDFs, audios o notas de voz y elige con los botones si van a Memoria o a Multimedia.",
          "• Envía un archivo .html y se abrirá en Guías tal cual.",
          "• /recordar comprar pan guarda una nota en Memoria.",
          "• /buscar diseño genera una búsqueda en tu biblioteca.",
          "• /ultimos muestra los últimos enlaces guardados.",
          "• /aleatorio te propone algo pendiente de leer."
        ].join("\n")
      end

      def capture_reply(url)
        result = LinkCapture.call(@user, url: url)
        if !result.success?
          "No he podido guardar el enlace: #{result.error}"
        elsif result.created
          link = result.link
          "Guardado: <b>#{ERB::Util.html_escape(link.display_title)}</b>\n#{ERB::Util.html_escape(link.domain)}\nLo estoy clasificando con IA. Te avisaré por aquí cuando esté listo."
        else
          "Ese enlace ya estaba en tu biblioteca: <b>#{ERB::Util.html_escape(result.link.display_title)}</b>"
        end
      end

      def recent_reply
        links = @user.links.recent.limit(5)
        return "Tu biblioteca está vacía. Envíame tu primer enlace." if links.empty?

        lines = links.map.with_index(1) { |link, index| "#{index}. #{ERB::Util.html_escape(link.display_title)} — #{ERB::Util.html_escape(link.domain)}" }
        [ "<b>Últimos enlaces</b>", *lines ].join("\n")
      end

      def search_reply(query)
        query = query.to_s.strip
        return "Dime qué quieres buscar: /buscar inteligencia artificial" if query.blank?

        links = @user.links.search(query).recent.limit(5)
        return "No he encontrado nada sobre «#{ERB::Util.html_escape(query)}»." if links.empty?

        lines = links.map.with_index(1) do |link, index|
          "#{index}. #{ERB::Util.html_escape(link.display_title)} — #{ERB::Util.html_escape(link.domain)}"
        end
        [ "<b>Resultados para «#{ERB::Util.html_escape(query)}»</b>", *lines ].join("\n")
      end

      def random_reply
        link = @user.links.unread.order(Arel.sql("RANDOM()")).first || @user.links.active.order(Arel.sql("RANDOM()")).first
        return "Todavía no hay nada que recomendarte." if link.nil?

        [
          "<b>Una lectura para hoy</b>",
          ERB::Util.html_escape(link.display_title),
          "#{ERB::Util.html_escape(link.domain)} · #{link.reading_minutes || "?"} min",
          ERB::Util.html_escape(link.excerpt(limit: 200)),
          "",
          ERB::Util.html_escape(link.canonical_url)
        ].join("\n")
      end
  end
end
