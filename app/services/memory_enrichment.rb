# Reads the attachment of a memory (OCR, vision, speech-to-text, PDF text) and
# proposes structured fields with DeepSeek. It never overwrites what the user
# already wrote.
class MemoryEnrichment
  SYSTEM_PROMPT = <<~PROMPT.freeze
    Eres el bibliotecario de Alexandria. Clasificas recuerdos personales que el
    dueño guarda desde Telegram: notas, objetos, lugares, eventos y secretos.

    Reglas:
    - Escribe en el mismo idioma del texto, el caption o la transcripción.
    - No inventes datos que no aparezcan en el archivo, el caption o el texto extraído.
    - Si no hay información suficiente, deja los campos vacíos y baja la confianza.
    - El resumen debe tener 2 o 3 frases y ser útil para recordar el archivo.
    - Los tags van en español, en minúsculas, sin almohadilla y sin duplicados (2 a 6).
    - Para eventos, event_at debe ser ISO 8601 local sin zona: "2027-06-12T21:00".
      Si solo hay fecha, usa las 00:00 y all_day=true.
    - Para lugares, location_name es el nombre del sitio y address la dirección si aparece.
    - Para objetos, location_name es dónde está el objeto.
    - Para secretos, no escribas la contraseña en el resumen. Rellena solo
      secret_label y secret_username si aparecen. deja secret_value vacío.

    Devuelve únicamente un objeto JSON:
    {
      "title": "título corto",
      "summary": "resumen de 2 a 3 frases",
      "body": "texto útil o descripción, o null",
      "event_at": "2027-06-12T21:00" o null,
      "all_day": false,
      "recurrence": "none" o "yearly",
      "location_name": null,
      "address": null,
      "tags": ["tag1", "tag2"],
      "secret_label": null,
      "secret_username": null,
      "confidence": 0.0
    }
  PROMPT

  def self.call(memory, client: nil)
    new(memory, client: client).call
  end

  def initialize(memory, client: nil)
    @memory = memory
    @user = memory.user
    @media = memory.media_item
    @client = client || (DeepSeekClient.new(api_key: @user.api_key, model: @user.deepseek_model) if @user.deepseek_configured?)
  end

  def call
    @memory.update_columns(ai_status: "processing", ai_error: nil)
    broadcast
    context = gather_context

    if @memory.secret?
      enrich_secret(context)
    elsif @client&.configured?
      response = @client.json(
        [
          { role: "system", content: SYSTEM_PROMPT },
          { role: "user", content: context }
        ],
        temperature: 0.2,
        max_tokens: 1_200
      )
      apply(response.content)
      @memory.update_columns(
        ai_status: "completed",
        ai_processed_at: Time.current,
        ai_error: nil,
        metadata: @memory.metadata.merge(
          "ai_tokens" => response.tokens,
          "ai_model" => response.model
        ).compact
      )
    else
      fallback(context)
    end

    @memory.reload
    broadcast
  rescue DeepSeekClient::Error => e
    @memory.update_columns(ai_status: "failed", ai_error: e.message.to_s.truncate(500))
    broadcast
    raise
  rescue StandardError => e
    Rails.logger.error("MemoryEnrichment failed for ##{@memory.id}: #{e.class} #{e.message}")
    @memory.update_columns(ai_status: "failed", ai_error: e.message.to_s.truncate(500))
    broadcast
    raise
  end

  private
    def broadcast
      Turbo::StreamsChannel.broadcast_replace_to(
        [ @user, :links ],
        target: ActionView::RecordIdentifier.dom_id(@memory),
        partial: "memories/card",
        locals: { memory: @memory }
      )
      Turbo::StreamsChannel.broadcast_replace_to(
        [ @user, :links ],
        target: ActionView::RecordIdentifier.dom_id(@memory, :ai_panel),
        partial: "memories/ai_panel",
        locals: { memory: @memory }
      )
    rescue StandardError => e
      Rails.logger.warn("Memory broadcast failed for ##{@memory.id}: #{e.message}")
    end

    def gather_context
      parts = [ "Tipo elegido: #{@memory.kind_label}" ]
      parts << "Título: #{@memory.title}" if @memory.title.present?
      parts << "Caption: #{@media.caption}" if @media&.caption.present?
      parts << "Nota del usuario: #{@memory.body}" if @memory.body.present?
      parts << "Lugar indicado: #{[ @memory.location_name, @memory.address ].compact_blank.join(', ')}" if [ @memory.location_name, @memory.address ].any?(&:present?)

      if @media
        parts << "Archivo: #{@media.filename} (#{@media.kind_label}, #{@media.content_type})"

        # Secrets are never sent to the AI here. If the user explicitly allows
        # it, enrich_secret performs a single OCR call and nothing else.
        unless @memory.secret?
          extracted = MediaTextExtractor.call(@media)
          parts << "Texto extraído:\n#{extracted.truncate(8_000)}" if extracted.present?

          if @media.audio?
            transcript = transcribe
            parts << "Transcripción:\n#{transcript}" if transcript.present?
          elsif @media.image?
            ocr = safe_ocr
            parts << "Texto OCR:\n#{ocr.truncate(6_000)}" if ocr.present?
            description = safe_vision
            parts << "Descripción visual:\n#{description.truncate(4_000)}" if description.present?
          end
        end
      end

      parts.join("\n\n")
    end

    def transcribe
      return nil if @client.nil?

      result = AudioTranscription.call(@media, client: @client)
      if result.success?
        @memory.update_columns(metadata: @memory.metadata.merge("transcript" => result.text))
        result.text
      else
        @memory.update_columns(metadata: @memory.metadata.merge("transcription_error" => result.error)) if result.error.present?
        nil
      end
    end

    def safe_ocr
      return nil if @client.nil?

      @client.ocr(data: @media.file_data, filename: @media.filename, content_type: @media.file_type)
    rescue DeepSeekClient::Error => e
      Rails.logger.warn("OCR failed for memory ##{@memory.id}: #{e.message}")
      @memory.update_columns(metadata: @memory.metadata.merge("ocr_error" => e.message.truncate(200)))
      nil
    end

    def safe_vision
      return nil if @client.nil?

      response = @client.vision(
        "Describe en español y de forma sobria qué aparece en la imagen. " \
        "Si hay texto legible, transcríbelo. No inventes datos.",
        data: @media.file_data,
        content_type: @media.file_type
      )
      response.content
    rescue DeepSeekClient::Error => e
      Rails.logger.warn("Vision failed for memory ##{@memory.id}: #{e.message}")
      @memory.update_columns(metadata: @memory.metadata.merge("vision_error" => e.message.truncate(200)))
      nil
    end

    def enrich_secret(context)
      allow_ai = @memory.metadata.to_h["allow_ai"].present?
      if allow_ai && @client && @media&.image?
        text = safe_ocr
        if text.present?
          @memory.update_columns(
            secret: @memory.secret.presence || text,
            secret_label: @memory.secret_label.presence || @memory.title.presence,
            ai_status: "completed",
            ai_processed_at: Time.current,
            ai_error: nil
          )
        else
          @memory.update_columns(ai_status: "skipped", ai_processed_at: Time.current)
        end
      else
        @memory.update_columns(ai_status: "skipped", ai_processed_at: Time.current, ai_error: nil)
      end
    end

    def fallback(_context)
      title = @memory.title.presence || @media&.caption.to_s.squish.truncate(100).presence ||
        @media&.display_title.presence || @memory.kind_label
      tags = ([ @memory.kind_label.downcase, "memoria" ] + SearchTerms.call([ @media&.caption, @memory.body ].compact.join(" ")).first(4)).uniq.first(6)

      @memory.update_columns(
        title: @memory.title.presence || title,
        tags: @memory.tags_list.presence || tags,
        ai_status: "skipped",
        ai_processed_at: Time.current,
        ai_error: nil
      )
    end

    def apply(data)
      ai_tags = Array(data["tags"]).filter_map { |tag| tag.to_s.strip.downcase.delete_prefix("#").presence }.uniq
      tags = (@memory.tags_list + ai_tags).uniq.first(8)
      tags = @memory.tags_list if tags.empty?

      attributes = {
        title: @memory.title.presence || data["title"].to_s.strip.truncate(160).presence,
        body: @memory.body.presence || data["body"].to_s.strip.presence,
        location_name: @memory.location_name.presence || data["location_name"].to_s.strip.presence,
        address: @memory.address.presence || data["address"].to_s.strip.presence,
        secret_label: @memory.secret_label.presence || data["secret_label"].to_s.strip.presence,
        secret_username: @memory.secret_username.presence || data["secret_username"].to_s.strip.presence,
        tags: tags
      }

      if @memory.kind == "event" && @memory.event_at.blank?
        parsed = parse_event(data)
        if parsed
          attributes[:event_at] = parsed
          attributes[:all_day] = data["all_day"] == true || data["all_day"].to_s == "true"
          attributes[:recurrence] = data["recurrence"].to_s == "yearly" ? "yearly" : "none"
        end
      end

      @memory.assign_attributes(attributes.compact)
      @memory.metadata = @memory.metadata.merge(
        "summary" => data["summary"].to_s.strip.presence,
        "confidence" => data["confidence"].to_f
      ).compact
      @memory.save!
    end

    def parse_event(data)
      raw = data["event_at"].to_s.strip
      return nil if raw.blank?
      return nil if raw.match?(/\A(null|nil)\z/i)

      Time.zone.parse(raw)
    rescue ArgumentError
      nil
    end
end
