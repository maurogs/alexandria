import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["input", "status"]

  update() {
    const file = this.inputTarget.files && this.inputTarget.files[0]
    if (!file) {
      this.element.classList.remove("has-file")
      if (this.hasStatusTarget) this.statusTarget.textContent = "Ningún archivo seleccionado"
      return
    }

    this.element.classList.add("has-file")
    if (this.hasStatusTarget) {
      this.statusTarget.textContent = `Seleccionado: ${file.name} (${this.formatBytes(file.size)})`
    }
  }

  formatBytes(bytes) {
    if (bytes < 1024) return `${bytes} B`
    if (bytes < 1024 * 1024) return `${(bytes / 1024).toFixed(1)} KB`
    return `${(bytes / (1024 * 1024)).toFixed(1)} MB`
  }
}
