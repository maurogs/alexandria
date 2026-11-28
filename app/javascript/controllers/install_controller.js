import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  connect() {
    this.promptEvent = null
    this.onPrompt = (event) => {
      event.preventDefault()
      this.promptEvent = event
      this.element.hidden = false
    }
    this.onInstalled = () => {
      this.element.hidden = true
      if (window.Alexandria) window.Alexandria.toast("Alexandria instalada. Ya puedes compartir enlaces desde el móvil.")
    }
    window.addEventListener("beforeinstallprompt", this.onPrompt)
    window.addEventListener("appinstalled", this.onInstalled)
  }

  disconnect() {
    window.removeEventListener("beforeinstallprompt", this.onPrompt)
    window.removeEventListener("appinstalled", this.onInstalled)
  }

  async prompt() {
    if (!this.promptEvent) {
      if (window.Alexandria) window.Alexandria.toast("Usa el menú del navegador → Añadir a pantalla de inicio")
      return
    }
    this.promptEvent.prompt()
    await this.promptEvent.userChoice
    this.promptEvent = null
  }
}
