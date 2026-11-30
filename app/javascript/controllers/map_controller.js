import { Controller } from "@hotwired/stimulus"

// Loads Leaflet only when a map is actually shown.
export default class extends Controller {
  static values = { markers: Array, lat: Number, lng: Number, zoom: Number }

  async connect() {
    const markers = this.markersValue || []
    const single = Number.isFinite(this.latValue) && Number.isFinite(this.lngValue)
    if (!markers.length && !single) return

    try {
      const L = await import("leaflet")
      this.map = L.map(this.element, { scrollWheelZoom: false })
      L.tileLayer("https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png", {
        maxZoom: 19,
        attribution: '&copy; <a href="https://www.openstreetmap.org/copyright">OpenStreetMap</a>'
      }).addTo(this.map)

      const points = markers.length
        ? markers
        : [{ lat: this.latValue, lng: this.lngValue, title: this.element.dataset.mapTitle }]

      points.forEach((point) => {
        const marker = L.circleMarker([point.lat, point.lng], {
          radius: 9,
          color: "#b45309",
          weight: 2,
          fillColor: "#b45309",
          fillOpacity: 0.85
        }).addTo(this.map)

        if (point.title) {
          const link = point.url ? `<br><a href="${this.escape(point.url)}">Abrir recuerdo</a>` : ""
          marker.bindPopup(`<strong>${this.escape(point.title)}</strong>${link}`)
        }
      })

      if (points.length === 1) {
        this.map.setView([points[0].lat, points[0].lng], this.zoomValue > 0 ? this.zoomValue : 15)
      } else {
        this.map.fitBounds(points.map((point) => [point.lat, point.lng]), { padding: [32, 32] })
      }

      setTimeout(() => this.map.invalidateSize(), 120)
    } catch (error) {
      console.warn("Leaflet failed to load", error)
      this.element.hidden = true
    }
  }

  disconnect() {
    if (this.map) this.map.remove()
  }

  escape(value) {
    const div = document.createElement("div")
    div.textContent = value == null ? "" : String(value)
    return div.innerHTML
  }
}
