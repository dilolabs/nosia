import { Controller } from "@hotwired/stimulus"

// Picks a note's emoji icon and saves it without touching the note's content.
export default class extends Controller {
  static targets = [ "button", "panel" ]
  static values = { url: String, fallback: String }

  toggle() {
    this.panelTarget.hidden ? this.open() : this.close()
  }

  open() {
    this.panelTarget.hidden = false
    this.buttonTarget.setAttribute("aria-expanded", "true")
    this.panelTarget.querySelector("button")?.focus()
  }

  close() {
    this.panelTarget.hidden = true
    this.buttonTarget.setAttribute("aria-expanded", "false")
  }

  closeOnEscape(event) {
    if (event.key !== "Escape" || this.panelTarget.hidden) return
    this.close()
    this.buttonTarget.focus()
  }

  closeOutside(event) {
    if (!this.element.contains(event.target)) this.close()
  }

  async choose(event) {
    const icon = event.currentTarget.dataset.noteIconChoice || ""
    const response = await fetch(this.urlValue, {
      method: "PATCH",
      headers: { "Content-Type": "application/json", Accept: "application/json", "X-CSRF-Token": this.#csrfToken },
      body: JSON.stringify({ icon })
    })
    if (!response.ok) return

    const saved = (await response.json()).icon
    this.buttonTarget.textContent = saved || this.fallbackValue
    this.panelTarget.querySelectorAll(".ds-icon-choice").forEach(choice => {
      choice.setAttribute("aria-pressed", String(choice.dataset.noteIconChoice === saved))
    })
    this.close()
    this.buttonTarget.focus()
  }

  get #csrfToken() {
    return document.querySelector("meta[name='csrf-token']")?.content
  }
}
