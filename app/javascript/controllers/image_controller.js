import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  hide(event) {
    event.currentTarget.style.display = "none"
  }
}
