import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["input", "show", "hide"]

  toggle() {
    const isPassword = this.inputTarget.type === "password"
    this.inputTarget.type = isPassword ? "text" : "password"
    if (this.hasShowTarget) this.showTarget.hidden = isPassword
    if (this.hasHideTarget) this.hideTarget.hidden = !isPassword
  }
}
