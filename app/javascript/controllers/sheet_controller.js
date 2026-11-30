import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["panel"]

  connect() {
    this.onKeydown = (event) => {
      if (event.key === "Escape") this.close()
    }
    document.addEventListener("keydown", this.onKeydown)
  }

  disconnect() {
    document.removeEventListener("keydown", this.onKeydown)
    document.body.classList.remove("sheet-open")
  }

  open(event) {
    event.preventDefault()
    this.panelTarget.hidden = false
    document.body.classList.add("sheet-open")
    requestAnimationFrame(() => this.panelTarget.classList.add("is-open"))
  }

  close(event) {
    if (event) event.preventDefault()
    this.panelTarget.classList.remove("is-open")
    document.body.classList.remove("sheet-open")
    setTimeout(() => { if (this.hasPanelTarget) this.panelTarget.hidden = true }, 180)
  }
}
