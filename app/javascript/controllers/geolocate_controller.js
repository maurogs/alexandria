import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["lat", "lng"]

  use(event) {
    event.preventDefault()
    if (!navigator.geolocation) {
      this.toast("Este navegador no permite geolocalización", "alert")
      return
    }

    navigator.geolocation.getCurrentPosition(
      (position) => {
        this.latTarget.value = position.coords.latitude.toFixed(6)
        this.lngTarget.value = position.coords.longitude.toFixed(6)
        this.toast("Ubicación actual añadida")
      },
      () => this.toast("No se pudo obtener la ubicación", "alert"),
      { enableHighAccuracy: true, timeout: 8_000 }
    )
  }

  toast(message, type = "notice") {
    if (window.Alexandria) window.Alexandria.toast(message, type)
  }
}
