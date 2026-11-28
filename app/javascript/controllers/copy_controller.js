import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static values = { text: String }

  async copy() {
    const text = this.textValue || this.element.dataset.copyText || ""
    try {
      await navigator.clipboard.writeText(text)
      this.feedback("Copiado al portapapeles")
    } catch (error) {
      const input = document.createElement("textarea")
      input.value = text
      document.body.appendChild(input)
      input.select()
      document.execCommand("copy")
      input.remove()
      this.feedback("Copiado al portapapeles")
    }
  }

  feedback(message) {
    if (window.Alexandria) window.Alexandria.toast(message)
    this.element.classList.add("is-active")
    setTimeout(() => this.element.classList.remove("is-active"), 1400)
  }
}
