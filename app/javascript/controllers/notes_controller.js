import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["field", "status", "count"]
  static values = { url: String }

  connect() {
    this.timer = null
  }

  disconnect() {
    clearTimeout(this.timer)
  }

  queue() {
    this.updateCount()
    if (this.hasStatusTarget) this.setStatus("Escribiendo…")
    clearTimeout(this.timer)
    this.timer = setTimeout(() => this.save(), 900)
  }

  async save(event) {
    if (event) event.preventDefault()
    clearTimeout(this.timer)
    if (!this.hasFieldTarget) return

    if (this.hasStatusTarget) this.setStatus("Guardando…")

    const formData = new FormData(this.element)
    formData.set("link[notes]", this.fieldTarget.value)

    try {
      const response = await fetch(this.urlValue || this.element.action, {
        method: "POST",
        body: formData,
        headers: {
          "X-CSRF-Token": document.querySelector('meta[name="csrf-token"]')?.content || "",
          "X-Requested-With": "XMLHttpRequest",
          Accept: "text/vnd.turbo-stream.html, text/html"
        }
      })
      if (!response.ok) throw new Error("save failed")
      if (this.hasStatusTarget) this.setStatus("Guardado")
    } catch (error) {
      if (this.hasStatusTarget) this.setStatus("No se pudo guardar", true)
    }
  }

  updateCount() {
    if (!this.hasCountTarget) return
    const words = this.fieldTarget.value.trim().split(/\s+/).filter(Boolean).length
    this.countTarget.textContent = `${words} palabras`
  }

  setStatus(text, error = false) {
    this.statusTarget.textContent = text
    this.statusTarget.classList.toggle("is-saving", !error)
    this.statusTarget.style.color = error ? "var(--red)" : ""
  }
}
