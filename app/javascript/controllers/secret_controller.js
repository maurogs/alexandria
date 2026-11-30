import { Controller } from "@hotwired/stimulus"

// Reveals a stored secret on demand. The value is never rendered in the HTML.
export default class extends Controller {
  static targets = ["value", "revealButton", "copyButton"]
  static values = { url: String }

  async reveal() {
    try {
      const response = await fetch(this.urlValue, { headers: { Accept: "application/json" } })
      if (!response.ok) throw new Error("reveal failed")
      const data = await response.json()
      this.valueTarget.textContent = data.secret || "(vacío)"
      this.valueTarget.classList.add("is-visible")
      this.revealButtonTarget.hidden = true
      if (this.hasCopyButtonTarget) this.copyButtonTarget.hidden = false
    } catch (error) {
      this.toast("No se pudo mostrar el secreto", "alert")
    }
  }

  async copy() {
    try {
      await navigator.clipboard.writeText(this.valueTarget.textContent)
      this.toast("Contraseña copiada")
    } catch (error) {
      this.toast("No se pudo copiar", "alert")
    }
  }

  toast(message, type = "notice") {
    if (window.Alexandria) window.Alexandria.toast(message, type)
  }
}
