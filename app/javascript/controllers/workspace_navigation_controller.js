import { Controller } from "@hotwired/stimulus"

// Coordinates the navigation dialog and its triggers in application/_orbite_shell.
export default class extends Controller {
  static targets = ["panel", "trigger"]
  static values = { history: Boolean }
  static outlets = ["chat-dialog"]

  connect() {
    this.mobile = matchMedia("(max-width: 767px)")
    this.changed = () => this.layoutChanged()
    this.mobile.addEventListener("change", this.changed)
    this.reflect()
  }

  disconnect() {
    this.mobile.removeEventListener("change", this.changed)
  }

  layoutChanged() {
    if (!this.hasPanelTarget || !this.hasChatDialogOutlet || !this.panelTarget.open) return

    this.chatDialogOutlet.closeForLayout(this.panelTarget, this.fallback())
    this.reflect()
  }

  triggerTargetConnected() {
    this.reflect()
  }

  toggle(event) {
    event.preventDefault()
    this.chatDialogOutlet.openDialog(this.panelTarget, event.currentTarget)
    this.reflect()
  }

  // ⌘K / Ctrl+K opens the history palette on chat pages.
  palette(event) {
    if (!this.historyValue || !this.hasPanelTarget || !this.hasChatDialogOutlet) return
    // With text selected in an editor, ⌘K stays the editor's "insert link".
    if (event.target.closest?.("[contenteditable]") && !document.getSelection()?.isCollapsed) return

    // Captured before the editor, which would otherwise turn ⌘K into "insert link".
    event.preventDefault()
    event.stopPropagation()
    if (event.repeat) return

    if (this.panelTarget.matches(":modal")) return this.chatDialogOutlet.closeDialog(this.panelTarget, this.fallback())

    this.chatDialogOutlet.openDialog(this.panelTarget, document.activeElement === document.body ? this.fallback() : document.activeElement)
    this.reflect()
  }

  close(event) {
    event.preventDefault()
    this.chatDialogOutlet.closeDialog(this.panelTarget, this.fallback())
  }

  closed() {
    if (this.panelTarget.open) return

    this.reflect()
    this.revealFocusedRailTrigger()
  }

  revealFocusedRailTrigger() {
    const trigger = this.triggerTargets.find(element => element === document.activeElement)
    const rail = trigger?.closest(".n-orbite-rail")
    if (!rail) return

    const button = trigger.getBoundingClientRect(), box = rail.getBoundingClientRect()
    const top = box.top + rail.clientTop, bottom = top + rail.clientHeight
    if (button.top < top) rail.scrollTop += button.top - top
    else if (button.bottom > bottom) rail.scrollTop += button.bottom - bottom
  }

  fallback() {
    const candidates = [...this.triggerTargets, this.element.querySelector("#workspace-utilities-trigger"), this.element]
    return candidates.find(element => this.chatDialogOutlet.focusable(element))
  }

  reflect() {
    if (!this.hasPanelTarget) return

    this.triggerTargets.forEach(button => button.setAttribute("aria-expanded", String(this.panelTarget.open)))
  }

  preserve(event) {
    if (event.target === this.panelTarget && event.detail.attributeName === "open") event.preventDefault()
  }
}
