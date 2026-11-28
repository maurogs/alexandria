import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["input", "results"]

  connect() {
    this.dialog = this.element.querySelector("dialog.palette")
    this.opener = null
    this.selectedIndex = -1
    this.onKeydown = (event) => {
      const isMac = navigator.platform.toUpperCase().includes("MAC")
      const modifier = isMac ? event.metaKey : event.ctrlKey
      const isPaletteShortcut = modifier && event.key.toLowerCase() === "k"
      const isSlash = event.key === "/" && !this.isTyping(event.target)

      if (isPaletteShortcut || isSlash) {
        event.preventDefault()
        this.open()
      }
    }
    document.addEventListener("keydown", this.onKeydown)
    if (this.dialog) {
      this.dialog.addEventListener("close", () => {
        if (this.opener) this.opener.focus()
      })
      this.dialog.addEventListener("click", (event) => {
        if (event.target === this.dialog) this.close()
      })
    }
  }

  disconnect() {
    document.removeEventListener("keydown", this.onKeydown)
    clearTimeout(this.timer)
  }

  open(event) {
    if (event) event.preventDefault()
    this.opener = document.activeElement
    if (this.dialog && !this.dialog.open) this.dialog.showModal()
    requestAnimationFrame(() => {
      this.inputTarget.focus()
      this.inputTarget.select()
    })
  }

  close() {
    if (this.dialog && this.dialog.open) this.dialog.close()
  }

  search() {
    clearTimeout(this.timer)
    const query = this.inputTarget.value.trim()
    if (!query) {
      this.renderEmpty()
      return
    }
    this.timer = setTimeout(() => this.fetchResults(query), 180)
  }

  async fetchResults(query) {
    try {
      const response = await fetch(`/search?q=${encodeURIComponent(query)}`, {
        headers: { Accept: "application/json" }
      })
      if (!response.ok) throw new Error("search failed")
      const data = await response.json()
      this.render(data.results, query)
    } catch (error) {
      this.resultsTarget.innerHTML = `<p class="palette-hint">No se pudo buscar. Revisa la conexión.</p>`
    }
  }

  renderEmpty() {
    this.selectedIndex = -1
    this.resultsTarget.innerHTML = `
      <p class="palette-hint">Empieza a escribir para buscar en tu biblioteca.</p>
      <div class="palette-quick">
        ${this.quickItem("plus", "Guardar un enlace nuevo", "Pega una URL y deja que la IA la clasifique", "/quick_add")}
        ${this.quickItem("sparkles", "Preguntar a la biblioteca", "Encuentra ideas en todo lo que has guardado", "/ask")}
      </div>`
  }

  quickItem(icon, title, subtitle, href) {
    return `<a class="palette-item" href="${href}">
      <span class="palette-item-icon">${this.iconSvg(icon)}</span>
      <span class="palette-item-body"><strong>${this.escape(title)}</strong><small>${this.escape(subtitle)}</small></span>
      <svg xmlns="http://www.w3.org/2000/svg" width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="m9 18 6-6-6-6"/></svg>
    </a>`
  }

  render(results, query) {
    this.selectedIndex = -1
    if (!results.length) {
      this.resultsTarget.innerHTML = `
        <p class="palette-hint">No he encontrado nada para «${this.escape(query)}».</p>
        <a class="palette-item" href="/quick_add?text=${encodeURIComponent(query)}">
          <span class="palette-item-icon">${this.iconSvg("plus")}</span>
          <span class="palette-item-body"><strong>Guardar algo relacionado</strong><small>Pega una URL o crea una entrada nueva</small></span>
        </a>`
      return
    }

    this.resultsTarget.innerHTML = `
      <p class="palette-group-label">En tu biblioteca</p>
      ${results.map((result) => this.resultItem(result)).join("")}`
  }

  resultItem(result) {
    const thumb = result.thumbnail
      ? `<span class="palette-item-icon"><img src="${this.escape(result.thumbnail)}" alt="" loading="lazy" referrerpolicy="no-referrer"></span>`
      : `<span class="palette-item-icon">${this.iconSvg("book-open")}</span>`
    return `<a class="palette-item" href="${this.escape(result.url)}" role="option">
      ${thumb}
      <span class="palette-item-body">
        <strong>${this.escape(result.title)}</strong>
        <small>${this.escape(result.domain || "")} · ${this.escape(result.category || result.type_label || "")}</small>
      </span>
      ${result.favorite ? this.iconSvg("star") : this.iconSvg("arrow-up-right")}
    </a>`
  }

  keydown(event) {
    if (event.isComposing) return
    if (event.key === "Escape") {
      event.preventDefault()
      this.close()
      return
    }

    const items = Array.from(this.resultsTarget.querySelectorAll("a.palette-item"))
    if (!items.length) return

    if (event.key === "ArrowDown" || event.key === "ArrowUp") {
      event.preventDefault()
      this.selectedIndex = event.key === "ArrowDown"
        ? (this.selectedIndex + 1) % items.length
        : (this.selectedIndex - 1 + items.length) % items.length
      items.forEach((item, index) => {
        item.classList.toggle("is-selected", index === this.selectedIndex)
        if (index === this.selectedIndex) item.scrollIntoView({ block: "nearest" })
      })
    } else if (event.key === "Enter" && this.selectedIndex >= 0) {
      event.preventDefault()
      items[this.selectedIndex].click()
    }
  }

  isTyping(target) {
    return target && (target.tagName === "INPUT" || target.tagName === "TEXTAREA" || target.isContentEditable)
  }

  iconSvg(name) {
    const paths = {
      plus: '<path d="M5 12h14"/><path d="M12 5v14"/>',
      sparkles: '<path d="m12 3-1.9 5.8a2 2 0 0 1-1.3 1.3L3 12l5.8 1.9a2 2 0 0 1 1.3 1.3L12 21l1.9-5.8a2 2 0 0 1 1.3-1.3L21 12l-5.8-1.9a2 2 0 0 1-1.3-1.3Z"/>',
      star: '<polygon points="12 2 15.09 8.26 22 9.27 17 14.14 18.18 21.02 12 17.77 5.82 21.02 7 14.14 2 9.27 8.91 8.26 12 2"/>',
      "book-open": '<path d="M12 7v14"/><path d="M3 18a1 1 0 0 1-1-1V4a1 1 0 0 1 1-1h5a4 4 0 0 1 4 4 4 4 0 0 1 4-4h5a1 1 0 0 1 1 1v13a1 1 0 0 1-1 1h-6a3 3 0 0 0-3 3 3 3 0 0 0-3-3z"/>',
      "arrow-up-right": '<path d="M7 7h10v10"/><path d="M7 17 17 7"/>'
    }
    return `<svg xmlns="http://www.w3.org/2000/svg" width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">${paths[name] || paths["book-open"]}</svg>`
  }

  escape(value) {
    const div = document.createElement("div")
    div.textContent = value == null ? "" : String(value)
    return div.innerHTML
  }
}
