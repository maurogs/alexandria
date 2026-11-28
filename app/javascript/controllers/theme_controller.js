import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  connect() {
    this.apply(this.currentTheme())
  }

  toggle() {
    const next = this.currentTheme() === "dark" ? "light" : "dark"
    this.apply(next)
    try { localStorage.setItem("alexandria-theme", next) } catch (e) {}
  }

  currentTheme() {
    return document.documentElement.dataset.theme || "light"
  }

  apply(theme) {
    document.documentElement.dataset.theme = theme
    document.documentElement.style.colorScheme = theme
    const meta = document.querySelector('meta[name="theme-color"]')
    if (meta) meta.setAttribute("content", theme === "dark" ? "#141210" : "#FBF7EF")
  }
}
