import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static values = { title: String, url: String }

  async share() {
    if (navigator.share) {
      try {
        await navigator.share({ title: this.titleValue, url: this.urlValue })
        return
      } catch (error) {
        if (error.name === "AbortError") return
      }
    }

    try {
      await navigator.clipboard.writeText(this.urlValue)
      if (window.Alexandria) window.Alexandria.toast("Enlace copiado para compartir")
    } catch (error) {
      if (window.Alexandria) window.Alexandria.toast("No se pudo compartir el enlace", "alert")
    }
  }
}
