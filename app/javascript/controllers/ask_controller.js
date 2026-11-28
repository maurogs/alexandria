import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["input", "button", "loading"]

  connect() {
    this.autogrow()
    this.reset = () => this.finish()
    this.element.addEventListener("turbo:submit-end", this.reset)
  }

  disconnect() {
    this.element.removeEventListener("turbo:submit-end", this.reset)
  }

  autogrow() {
    if (!this.hasInputTarget) return
    this.inputTarget.style.height = "auto"
    this.inputTarget.style.height = `${Math.min(this.inputTarget.scrollHeight, 200)}px`
  }

  keydown(event) {
    if (event.isComposing) return
    if (event.key === "Enter" && !event.shiftKey) {
      event.preventDefault()
      if (this.hasInputTarget && this.inputTarget.value.trim()) this.element.requestSubmit()
    }
  }

  suggest(event) {
    if (!this.hasInputTarget) return
    this.inputTarget.value = event.currentTarget.dataset.value || ""
    this.autogrow()
    this.inputTarget.focus()
    this.element.requestSubmit()
  }

  loading() {
    if (this.hasLoadingTarget) this.loadingTarget.classList.add("is-visible")
    if (this.hasButtonTarget) {
      this.buttonTarget.disabled = true
      this.buttonTarget.dataset.label = this.buttonTarget.innerHTML
      this.buttonTarget.innerHTML = "Pensando…"
    }
  }

  finish() {
    if (this.hasLoadingTarget) this.loadingTarget.classList.remove("is-visible")
    if (this.hasButtonTarget && this.buttonTarget.disabled) {
      this.buttonTarget.disabled = false
      if (this.buttonTarget.dataset.label) this.buttonTarget.innerHTML = this.buttonTarget.dataset.label
    }
  }
}
