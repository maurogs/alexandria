module Telegram
  # The conversational flow for saving memories from Telegram: media arrives,
  # the bot asks what it is with inline buttons, and the answer fills the draft.
  class MemoryFlow
    def self.handle_message(user, message, client:, chat_id:)
      new(user, client: client, chat_id: chat_id).handle_message(message)
    end

    def self.handle_callback(user, callback, client:)
      new(user, client: client).handle_callback(callback)
    end

    def initialize(user, client:, chat_id: nil)
      @user = user
      @client = client
      @chat_id = chat_id
    end

    def handle_message(message)
      if html_document?(message)
        return false
      end

      if media_info(message)
        start_from_media(message)
        return true
      end

      if message["location"].present? || message["venue"].present?
        return handle_location(message)
      end

      text = message["text"].to_s.strip
      return false if text.blank?

      if (memory = pending_memory)
        # A link is a link: don't swallow it while waiting for a date or address.
        return false if text.match?(%r{https?://}i)

        handle_pending_text(memory, text)
        return true
      end

      if text.match?(/\A\/(recordar|recordatorio|nota)\b/i) || text.match?(/\A(recu[eé]rdame|apunta|anota)\b/i)
        create_note_from_text(text)
        return true
      end

      false
    end

    def handle_callback(callback)
      data = callback["data"].to_s
      return false unless data.start_with?("mem:")

      parts = data.split(":")
      action = parts[1]
      if parts.length >= 4
        kind = parts[2]
        id = parts[3]
      else
        kind = nil
        id = parts[2]
      end

      @chat_id = callback.dig("message", "chat", "id")&.to_s
      @client.answer_callback_query(callback["id"])

      memory = @user.memories.find_by(id: id)
      return false if memory.nil?

      case action
      when "k" then choose_kind(memory, kind)
      when "x" then discard(memory)
      when "sr" then read_secret(memory)
      when "ss" then skip_secret(memory)
      when "ds" then skip_date(memory)
      when "ps" then skip_place(memory)
      end

      true
    rescue TelegramClient::Error => e
      Rails.logger.warn("Telegram memory callback failed: #{e.message}")
      false
    end

    private
      def media_info(message)
        Telegram::MediaInfo.call(message)
      end

      def html_document?(message)
        document = message["document"]
        return false if document.blank?

        Guide::HTML_TYPES.include?(document["mime_type"].to_s.downcase) ||
          Guide::HTML_EXTENSIONS.include?(File.extname(document["file_name"].to_s).delete_prefix(".").downcase)
      end

      def start_from_media(message)
        info = media_info(message)
        return if info.nil?

        if info[:size].to_i > MediaItem::MAX_BYTES
          send_text("El archivo supera el límite de #{MediaItem::MAX_BYTES / 1.megabyte} MB.")
          return
        end

        memory = @user.memories.create!(
          kind: "note",
          status: "draft",
          source: "telegram",
          title: message["caption"].to_s.squish.truncate(120).presence,
          metadata: { "telegram_message_id" => message["message_id"] }
        )

        file = @client.get_file(info[:file_id])
        data = @client.download_file(file["file_path"])
        result = MediaCapture.call(
          @user,
          data: data,
          content_type: info[:content_type],
          filename: info[:filename],
          caption: message["caption"],
          telegram_file_id: info[:file_id],
          metadata: info[:metadata],
          memory: memory,
          enqueue_enrichment: false
        )

        unless result.success?
          memory.destroy
          send_text("No he podido guardar el archivo: #{ERB::Util.html_escape(result.error)}")
          return
        end

        ask_kind(memory, message)
      rescue TelegramClient::Error => e
        memory&.destroy
        send_text("No he podido descargar el archivo: #{ERB::Util.html_escape(e.message)}")
      end

      def ask_kind(memory, message)
        caption = message["caption"].to_s.strip
        text = +"<b>¿Qué es esto?</b>"
        text << "\n#{ERB::Util.html_escape(caption)}" if caption.present?
        text << "\n\nElige el tipo y lo guardo en Memoria. Si solo quieres el archivo, elige Multimedia."

        keyboard = {
          inline_keyboard: [
            [ button("📝 Nota", "mem:k:note:#{memory.id}"), button("📅 Evento", "mem:k:event:#{memory.id}") ],
            [ button("📍 Lugar", "mem:k:place:#{memory.id}"), button("📦 Objeto", "mem:k:object:#{memory.id}") ],
            [ button("🔐 Secreto", "mem:k:secret:#{memory.id}"), button("🖼 Solo multimedia", "mem:x:#{memory.id}") ]
          ]
        }
        send_text(text, reply_markup: keyboard)
      end

      def choose_kind(memory, kind)
        unless Memory::KINDS.include?(kind)
          send_text("No he reconocido ese tipo.")
          return
        end

        memory.update!(
          kind: kind,
          status: "active",
          metadata: memory.metadata.merge("awaiting" => nil).compact_blank
        )

        case kind
        when "note"
          MemoryEnrichmentJob.perform_later(memory.id) if memory.media_item.present?
          send_text("Nota guardada. La estoy organizando con IA.\n#{memory_link(memory)}")
        when "object"
          memory.update_columns(metadata: memory.metadata.merge("awaiting" => "object_location"))
          MemoryEnrichmentJob.perform_later(memory.id) if memory.media_item.present?
          send_text("¿Dónde está? Escríbeme el sitio, por ejemplo: «cajón del mueble del salón».")
        when "place"
          memory.update_columns(metadata: memory.metadata.merge("awaiting" => "place_location"))
          MemoryEnrichmentJob.perform_later(memory.id) if memory.media_item.present?
          send_text(
            "¿Añadir ubicación? Envíame un pin o escribe la dirección.",
            reply_markup: { inline_keyboard: [ [ button("Saltar", "mem:ps:#{memory.id}") ] ] }
          )
        when "event"
          memory.update_columns(metadata: memory.metadata.merge("awaiting" => "event_date"))
          MemoryEnrichmentJob.perform_later(memory.id) if memory.media_item.present?
          send_text(
            "¿Cuándo es? Envíame la fecha, por ejemplo «12/06/2027 21:00» o «12 de junio».",
            reply_markup: { inline_keyboard: [ [ button("Sin fecha", "mem:ds:#{memory.id}") ] ] }
          )
        when "secret"
          send_text(
            "Se guardará cifrado y fuera de la búsqueda normal. ¿Quieres que lea el texto de la foto?",
            reply_markup: {
              inline_keyboard: [
                [ button("Sí, leer el texto", "mem:sr:#{memory.id}"), button("No, guardar solo la foto", "mem:ss:#{memory.id}") ]
              ]
            }
          )
        end
      end

      def discard(memory)
        media = memory.media_item
        media&.update_columns(memory_id: nil)
        # Clear the association cache before destroying the draft, otherwise
        # dependent: :destroy would delete the file we just detached.
        memory.reload
        memory.destroy
        MediaEnrichmentJob.perform_later(media.id) if media.present?
        send_text("Guardado en Multimedia. La IA lo clasificará allí.")
      end

      def read_secret(memory)
        memory.update_columns(metadata: memory.metadata.merge("allow_ai" => true))
        MemoryEnrichmentJob.perform_later(memory.id) if memory.media_item.present?
        send_text("Leyendo la foto. Cuando termine, podrás verla en Memoria.\n#{memory_link(memory)}")
      end

      def skip_secret(memory)
        memory.update_columns(
          metadata: memory.metadata.merge("allow_ai" => false),
          ai_status: "skipped",
          ai_processed_at: Time.current
        )
        send_text("Guardado sin analizar. Puedes verlo y editarlo en Memoria.\n#{memory_link(memory)}")
      end

      def skip_date(memory)
        memory.update_columns(metadata: memory.metadata.merge("awaiting" => nil).compact_blank)
        send_text("Guardado como evento sin fecha.\n#{memory_link(memory)}")
      end

      def skip_place(memory)
        memory.update_columns(metadata: memory.metadata.merge("awaiting" => nil).compact_blank)
        send_text("Guardado sin ubicación.\n#{memory_link(memory)}")
      end

      def handle_pending_text(memory, text)
        case memory.awaiting
        when "object_location"
          memory.update!(location_name: text.truncate(200), metadata: memory.metadata.merge("awaiting" => nil).compact_blank)
          send_text("Guardado: <b>#{ERB::Util.html_escape(memory.display_title)}</b>\nDónde: #{ERB::Util.html_escape(text)}\n#{memory_link(memory)}")
        when "place_location"
          memory.update!(address: text.truncate(300), metadata: memory.metadata.merge("awaiting" => nil).compact_blank)
          GeocodeMemoryJob.perform_later(memory.id)
          send_text("Dirección guardada. Estoy situándola en el mapa.\n#{memory_link(memory)}")
        when "event_date"
          parsed = MemoryDateParser.call(text)
          if parsed.nil?
            send_text("No he entendido la fecha. Usa por ejemplo «12/06/2027 21:00» o «12 de junio».")
            return
          end

          memory.update!(
            event_at: parsed.time,
            all_day: parsed.all_day,
            metadata: memory.metadata.merge("awaiting" => nil).compact_blank
          )
          send_text("Evento guardado para <b>#{ERB::Util.html_escape(memory.date_label)}</b>.\n#{memory_link(memory)}")
        else
          send_text("No sé qué hacer con eso. Abre Memoria para editarlo.\n#{memory_link(memory)}")
        end
      end

      def handle_location(message)
        memory = pending_memory("place_location")
        return false if memory.nil?

        location = message["location"] || message.dig("venue", "location") || {}
        venue = message["venue"] || {}
        return false if location.blank?

        memory.update!(
          latitude: location["latitude"],
          longitude: location["longitude"],
          location_name: memory.location_name.presence || venue["title"].presence,
          address: memory.address.presence || venue["address"].presence,
          metadata: memory.metadata.merge("awaiting" => nil).compact_blank
        )
        send_text("Ubicación guardada.\n#{memory_link(memory)}")
        true
      end

      def create_note_from_text(text)
        content = text.sub(%r{\A/(recordar|recordatorio|nota)\b}i, "").sub(/\A(recu[eé]rdame|apunta|anota)\b/i, "").strip
        return send_text("Dime qué quieres recordar.") if content.blank?

        memory = @user.memories.create!(
          kind: "note",
          status: "active",
          source: "telegram",
          title: content.truncate(120),
          body: content
        )
        send_text("Nota guardada: <b>#{ERB::Util.html_escape(memory.display_title)}</b>\n#{memory_link(memory)}")
      end

      def pending_memory(awaiting = nil)
        scope = @user.memories.where(status: %w[draft active]).where("metadata->>'awaiting' IS NOT NULL")
        scope = scope.where("metadata->>'awaiting' = ?", awaiting) if awaiting.present?
        scope.order(updated_at: :desc).first
      end

      def memory_link(memory)
        AppUrl.path("/memoria/#{memory.id}")
      end

      def button(text, data)
        { text: text, callback_data: data }
      end

      def send_text(text, reply_markup: nil)
        @client.send_message(@chat_id, text, reply_markup: reply_markup)
      end
  end
end
