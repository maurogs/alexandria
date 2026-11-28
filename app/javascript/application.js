// Configure your import map in config/importmap.rb. Read more: https://github.com/rails/importmap-rails
import "@hotwired/turbo-rails"
import "controllers"

window.Alexandria = {
  toast(message, type = "notice") {
    const stack = document.getElementById("toasts")
    if (!stack) return

    const toast = document.createElement("div")
    toast.className = "toast"
    toast.setAttribute("role", "status")
    toast.innerHTML = `
      <svg xmlns="http://www.w3.org/2000/svg" width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="${type === "alert" ? "#f09191" : "#e8a04a"}" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true" style="flex:none;margin-top:1px">
        ${type === "alert" ? '<path d="m21.73 18-8-14a2 2 0 0 0-3.48 0l-8 14A2 2 0 0 0 4 21h16a2 2 0 0 0 1.73-3Z"/><path d="M12 9v4"/><path d="M12 17h.01"/>' : '<path d="M20 6 9 17l-5-5"/>'}
      </svg>
      <span></span>`
    toast.querySelector("span").textContent = message
    stack.appendChild(toast)
    setTimeout(() => {
      toast.style.transition = "opacity 200ms ease, transform 200ms ease"
      toast.style.opacity = "0"
      toast.style.transform = "translateY(6px)"
      setTimeout(() => toast.remove(), 220)
    }, 3200)
  }
}

if ("serviceWorker" in navigator) {
  window.addEventListener("load", () => {
    navigator.serviceWorker.register("/service-worker", { scope: "/" }).catch(() => {})
  })
}
