class SettingsController < ApplicationController
  def show
    @link_count = current_user.links.count
    @ai_pending = current_user.links.where(ai_status: %w[pending failed]).count
    @media_count = current_user.media_items.count
  end

  def update
    if params[:section] == "password"
      update_password
    else
      update_profile
    end
  end

  def test_ai
    client = DeepSeekClient.new(api_key: current_user.api_key, model: current_user.deepseek_model)
    response = client.chat([ { role: "user", content: "Responde exactamente: Alexandria funciona." } ], max_tokens: 20)
    redirect_to settings_path, notice: "DeepSeek conectado. Respuesta: «#{response.content.truncate(80)}»"
  rescue DeepSeekClient::Error => e
    redirect_to settings_path, alert: "Error de DeepSeek: #{e.message}"
  end

  def test_telegram
    client = TelegramClient.new(current_user.telegram_bot_token)
    me = client.get_me
    if current_user.telegram_chat_id.present?
      client.send_message(current_user.telegram_chat_id, "Alexandria está conectada. Envíame cualquier enlace y lo guardaré.")
      redirect_to settings_path, notice: "Telegram conectado como @#{me['username']}. Te he enviado un mensaje de prueba."
    else
      redirect_to settings_path, notice: "Bot válido: @#{me['username']}. Ahora envíale /start desde tu móvil para vincular tu chat."
    end
  rescue TelegramClient::Error => e
    redirect_to settings_path, alert: "Error de Telegram: #{e.message}"
  end

  def regenerate_token
    current_user.regenerate_api_token!
    redirect_to settings_path, notice: "Nuevo token generado. Actualiza tus atajos móviles."
  end

  def delete_links
    if params[:confirm] == "ELIMINAR"
      count = current_user.links.count
      current_user.links.destroy_all
      redirect_to settings_path, notice: "Se han eliminado #{count} enlaces de tu biblioteca."
    else
      redirect_to settings_path, alert: "Escribe ELIMINAR para confirmar el borrado."
    end
  end

  def reprocess
    scope = params[:all] == "true" ? current_user.links : current_user.links.where.not(ai_status: "completed")
    count = 0
    scope.find_each do |link|
      LinkEnrichmentJob.perform_later(link.id)
      count += 1
    end
    redirect_to settings_path, notice: count.zero? ? "No hay enlaces pendientes de analizar." : "Reanalizando #{count} enlaces con IA…"
  end

  private
    def update_profile
      attrs = params.require(:user).permit(:name, :email_address, :deepseek_model, :telegram_chat_id)
      new_key = params.dig(:user, :deepseek_api_key).presence
      new_bot = params.dig(:user, :telegram_bot_token).presence
      attrs[:deepseek_api_key] = new_key if new_key
      if new_bot
        attrs[:telegram_bot_token] = new_bot
        if new_bot != current_user.telegram_bot_token
          attrs[:telegram_chat_id] = nil
          attrs[:telegram_offset] = 0
        end
      end
      if params[:clear_deepseek].present?
        attrs[:deepseek_api_key] = nil
      end
      if params[:clear_telegram].present?
        attrs[:telegram_bot_token] = nil
        attrs[:telegram_chat_id] = nil
        attrs[:telegram_offset] = 0
      end

      if current_user.update(attrs)
        redirect_to settings_path, notice: "Ajustes guardados."
      else
        redirect_to settings_path, alert: current_user.errors.full_messages.to_sentence
      end
    end

    def update_password
      user = current_user
      if user.authenticate(params[:current_password])
        if params[:password].to_s.length < 8
          redirect_to settings_path, alert: "La nueva contraseña debe tener al menos 8 caracteres."
        elsif user.update(password: params[:password], password_confirmation: params[:password_confirmation])
          redirect_to settings_path, notice: "Contraseña actualizada."
        else
          redirect_to settings_path, alert: user.errors.full_messages.to_sentence
        end
      else
        redirect_to settings_path, alert: "La contraseña actual no es correcta."
      end
    end
end
