import { Controller } from "@hotwired/stimulus"

// One-tap paste for URL fields. Mobile browsers make long-press + Paste
// awkward, so we read the clipboard on an explicit user gesture.
export default class extends Controller {
  static targets = ["input", "button"]

  connect() {
    this.toggle()
  }

  toggle() {
    if (!this.hasButtonTarget || !this.hasInputTarget) return
    this.buttonTarget.hidden = this.inputTarget.value.trim().length > 0
  }

  async paste(event) {
    event.preventDefault()
    if (!this.hasInputTarget) return

    const input = this.inputTarget
    try {
      if (!navigator.clipboard || !navigator.clipboard.readText) {
        throw new Error("clipboard unavailable")
      }

      const text = (await navigator.clipboard.readText()).trim()
      if (!text) {
        this.toast("El portapapeles está vacío")
        return
      }

      input.value = text
      input.dispatchEvent(new Event("input", { bubbles: true }))
      input.focus()
      this.toggle()
      this.toast("Pegado")
    } catch (error) {
      input.focus()
      this.toast("Mantén pulsado el campo para pegar")
    }
  }

  toast(message) {
    if (window.Alexandria) window.Alexandria.toast(message)
  }
}
