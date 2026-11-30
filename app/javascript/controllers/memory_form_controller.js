import { Controller } from "@hotwired/stimulus"

// Switches the visible fields for each memory kind. Hidden sections are
// disabled so their inputs never overwrite the visible ones.
export default class extends Controller {
  static targets = ["kind", "section", "kindButton"]

  connect() {
    this.apply(this.kindTarget.value || "note")
  }

  pick(event) {
    event.preventDefault()
    const kind = event.currentTarget.dataset.kind
    if (!kind) return
    this.kindTarget.value = kind
    this.apply(kind)
  }

  apply(kind) {
    this.kindButtonTargets.forEach((button) => {
      const active = button.dataset.kind === kind
      button.classList.toggle("is-active", active)
      button.setAttribute("aria-pressed", active ? "true" : "false")
    })

    this.sectionTargets.forEach((section) => {
      const sectionKind = section.dataset.kind
      const visible = sectionKind === "all" || sectionKind === kind
      section.hidden = !visible
      section.querySelectorAll("input, select, textarea").forEach((field) => {
        if (field.dataset.alwaysEnabled === "true") return
        field.disabled = !visible
      })
    })
  }
}
