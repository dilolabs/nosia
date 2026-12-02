import { Controller } from "@hotwired/stimulus"
import { Lexical } from "lexxy"

// Lexxy 0.9 renders checklists but loads every item unchecked and has no click toggle.
export default class extends Controller {
  static values = { html: String }

  connect() {
    // Lexxy may finish initializing before this controller connects.
    if (this.element.editor) this.restore()
  }

  restore() {
    if (this.restored) return
    this.restored = true

    const states = Array.from(this.#parse(this.htmlValue).querySelectorAll("li[aria-checked]"),
      item => item.getAttribute("aria-checked") === "true")
    if (!states.includes(true)) return

    this.dispatch("restoring")
    this.element.editor.update(() => {
      this.#checklistItems(Lexical.$getRoot()).forEach((item, index) => {
        if (states[index]) item.setChecked(true)
      })
    }, { discrete: true })
    this.dispatch("restored")
  }

  toggle(event) {
    const element = event.target.closest?.("li[role='checkbox']")
    if (!element || !this.element.contains(element) || !this.#onBox(element, event)) return

    event.preventDefault()
    this.element.editor.update(() => {
      Lexical.$getNearestNodeFromDOMNode(element)?.toggleChecked?.()
    })
  }

  #parse(html) {
    return new DOMParser().parseFromString(html || "", "text/html")
  }

  #checklistItems(node, items = []) {
    if (node.getListType?.() === "check") {
      node.getChildren().forEach(child => { if (child.setChecked) items.push(child) })
    }
    node.getChildren?.().forEach(child => this.#checklistItems(child, items))
    return items
  }

  #onBox(element, event) {
    const box = parseFloat(getComputedStyle(element).paddingInlineStart) || 0
    return event.clientX - element.getBoundingClientRect().left <= box
  }
}
