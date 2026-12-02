import { Controller } from "@hotwired/stimulus"

// Coordinates the navigation dialog and its triggers in application/_orbite_shell.
export default class extends Controller {
  static targets = ["panel", "trigger"]
  static values = { history: Boolean }
  static outlets = ["chat-dialog"]

  connect() {
    this.mobile = matchMedia("(max-width: 767px)")
    this.wide = matchMedia("(min-width: 96rem)")
    this.changed = () => this.layoutChanged()
    this.mobile.addEventListener("change", this.changed)
    this.wide.addEventListener("change", this.changed)
    this.syncDock()
  }

  disconnect() {
    this.mobile.removeEventListener("change", this.changed)
    this.wide.removeEventListener("change", this.changed)
  }

  layoutChanged() {
    if (!this.hasPanelTarget || !this.hasChatDialogOutlet) return

    if (this.panelTarget.matches(":modal")) this.chatDialogOutlet.closeForLayout(this.panelTarget, this.fallback())
    this.syncDock()
  }

  triggerTargetConnected() {
    this.reflect()
  }

  get canDock() {
    return this.historyValue && this.wide?.matches
  }

  syncDock() {
    if (!this.hasPanelTarget || !this.hasChatDialogOutlet || !this.wide) return

    const panel = this.panelTarget
    if (!panel.matches(":modal")) {
      const dock = this.canDock && sessionStorage.getItem("nosia.chat.history") !== "collapsed"
      if (dock) {
        panel.dataset.historyDocked = ""
        panel.open = true
      } else if (panel.hasAttribute("data-history-docked")) {
        delete panel.dataset.historyDocked
        this.chatDialogOutlet.closeForLayout(panel, this.fallback())
      }
    }
    this.reflect()
  }

  toggle(event) {
    event.preventDefault()
    if (this.canDock) {
      this.setDocked(!this.panelTarget.hasAttribute("data-history-docked"))
    } else {
      this.chatDialogOutlet.openDialog(this.panelTarget, event.currentTarget)
      this.reflect()
    }
  }

  setDocked(docked) {
    sessionStorage.setItem("nosia.chat.history", docked ? "expanded" : "collapsed")
    this.syncDock()
  }

  // ⌘K / Ctrl+K focuses the sidebar search or opens the history palette.
  palette(event) {
    if (!this.historyValue || !this.hasPanelTarget || !this.hasChatDialogOutlet) return
    // With text selected in an editor, ⌘K stays the editor's "insert link".
    if (event.target.closest?.("[contenteditable]") && !document.getSelection()?.isCollapsed) return

    // Captured before the editor, which would otherwise turn ⌘K into "insert link".
    event.preventDefault()
    event.stopPropagation()
    if (event.repeat) return

    if (this.panelTarget.hasAttribute("data-history-docked") && this.panelTarget.open) {
      this.panelTarget.querySelector("#chat-history-search")?.focus()
      return
    }
    if (this.panelTarget.matches(":modal")) return this.chatDialogOutlet.closeDialog(this.panelTarget, this.fallback())

    this.chatDialogOutlet.openDialog(this.panelTarget, document.activeElement === document.body ? this.fallback() : document.activeElement)
    this.reflect()
  }

  close(event) {
    event.preventDefault()
    if (this.panelTarget.hasAttribute("data-history-docked")) this.setDocked(false)
    else this.chatDialogOutlet.closeDialog(this.panelTarget, this.fallback())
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

    this.triggerTargets.forEach(button => {
      button.setAttribute("aria-expanded", String(this.panelTarget.open))
      if (this.canDock) {
        button.removeAttribute("aria-haspopup")
        const label = this.panelTarget.hasAttribute("data-history-docked") ? button.dataset.collapseLabel : button.dataset.expandLabel
        if (label) {
          button.setAttribute("aria-label", label)
          button.title = label
        }
      } else {
        button.setAttribute("aria-haspopup", "dialog")
        if (button.dataset.expandLabel) {
          button.removeAttribute("aria-label")
          button.removeAttribute("title")
        }
      }
    })
  }

  preserve(event) {
    if (event.target === this.panelTarget && ["open", "data-history-docked"].includes(event.detail.attributeName)) event.preventDefault()
  }
}
