import { Controller } from "@hotwired/stimulus"

// Interactive specimens of the /design style guide (local only).
// Usage: data-controller="design-specimen" on the guide; buttons call replay, validate,
// openDialog, dialogClick, toast and think. All words come from data attributes.
export default class extends Controller {
  static targets = [ "email", "hint", "dialog", "toasts", "toastTemplate", "composer", "status" ]

  replay(event) {
    const motion = event.currentTarget.closest("[data-motion]")
    motion.classList.remove("is-playing")
    void motion.offsetWidth
    motion.classList.add("is-playing")
  }

  validate(event) {
    event.preventDefault()
    const field = this.emailTarget
    const valid = field.value.includes("@") && field.checkValidity()
    field.setAttribute("aria-invalid", "false")
    void field.offsetWidth
    field.setAttribute("aria-invalid", String(!valid))
    this.hintTarget.textContent = valid ? field.dataset.ok : field.dataset.error
    this.hintTarget.classList.toggle("is-error", !valid)
  }

  openDialog() {
    this.dialogTarget.showModal()
  }

  dialogClick(event) {
    if (event.target === this.dialogTarget || event.target.closest("[data-design-close]")) this.dialogTarget.close()
  }

  toast(event) {
    this.#showToast(event.currentTarget.dataset.message)
  }

  think(event) {
    const { thinking, ready } = event.currentTarget.dataset
    this.composerTarget.classList.add("is-thinking")
    this.statusTarget.textContent = thinking
    clearTimeout(this.thinkingTimer)
    this.thinkingTimer = setTimeout(() => {
      this.composerTarget.classList.remove("is-thinking")
      this.statusTarget.textContent = ""
      this.#showToast(ready)
    }, 2400)
  }

  disconnect() {
    clearTimeout(this.thinkingTimer)
  }

  #showToast(message) {
    const toast = this.toastTemplateTarget.content.firstElementChild.cloneNode(true)
    toast.querySelector("[data-toast-message]").textContent = message
    this.toastsTarget.append(toast)
    setTimeout(() => {
      toast.classList.add("is-leaving")
      toast.addEventListener("animationend", () => toast.remove(), { once: true })
    }, 2600)
  }
}
