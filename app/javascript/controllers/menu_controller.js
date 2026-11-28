import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["panel"]

  connect() {
    this.onDocumentClick = (event) => {
      if (!this.element.contains(event.target)) this.close()
    }
    this.onKeydown = (event) => {
      if (event.key === "Escape") this.close()
    }
    document.addEventListener("click", this.onDocumentClick)
    document.addEventListener("keydown", this.onKeydown)
  }

  disconnect() {
    document.removeEventListener("click", this.onDocumentClick)
    document.removeEventListener("keydown", this.onKeydown)
  }

  toggle(event) {
    event.preventDefault()
    event.stopPropagation()
    const isOpen = !this.panelTarget.hidden
    if (!isOpen) {
      document.querySelectorAll(".popover").forEach((panel) => {
        if (panel !== this.panelTarget) panel.hidden = true
      })
      document.querySelectorAll('[aria-expanded="true"]').forEach((button) => button.setAttribute("aria-expanded", "false"))
    }
    this.panelTarget.hidden = isOpen
    event.currentTarget.setAttribute("aria-expanded", String(!isOpen))
  }

  close() {
    if (!this.hasPanelTarget || this.panelTarget.hidden) return
    this.panelTarget.hidden = true
    const button = this.element.querySelector("[aria-expanded]")
    if (button) button.setAttribute("aria-expanded", "false")
  }
}
