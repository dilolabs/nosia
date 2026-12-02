import { Controller } from "@hotwired/stimulus"
import { Lexical } from "lexxy"

// Document-style writing around the Lexxy editor: Enter from the title, the "/" block menu
// and a "+" affordance beside the current block. Formatting lives in the docked toolbar (Aa).
//
// Lexxy 0.9 opens, filters and positions prompt menus, but splices editor templates inside
// the current paragraph and cannot replace multi-character triggers. This controller
// chooses the item itself in the capture phase, before Lexical or Lexxy see the key.
export default class extends Controller {
  static targets = [ "plus" ]

  connect() {
    this.editorElement = this.element.querySelector("lexxy-editor")
    document.addEventListener("keydown", this.#chooseWithKey, true)
    document.addEventListener("click", this.#chooseWithPointer, true)
  }

  disconnect() {
    document.removeEventListener("keydown", this.#chooseWithKey, true)
    document.removeEventListener("click", this.#chooseWithPointer, true)
  }

  enterBody(event) {
    if (event.isComposing) return

    event.preventDefault()
    this.#content?.focus()
  }

  trackBlock(event) {
    if (!this.hasPlusTarget) return

    const block = event.target.closest?.(".lexxy-editor__content > *")
    if (!block) return

    this.hoveredBlock = block
    const box = block.getBoundingClientRect()
    const frame = this.element.getBoundingClientRect()
    this.plusTarget.style.insetBlockStart = `${box.top - frame.top}px`
    this.plusTarget.hidden = false
  }

  openBlockMenu() {
    const block = this.hoveredBlock?.isConnected ? this.hoveredBlock : this.#content?.lastElementChild
    if (!block || !this.#editor) return

    this.#editor.update(() => {
      const node = Lexical.$getNearestNodeFromDOMNode(block)
      node?.selectEnd?.()
      Lexical.$getSelection()?.insertText?.("/")
    })
    this.#content?.focus()
  }

  // -- Prompt choice ----------------------------------------------------------

  #chooseWithKey = (event) => {
    if (!["Enter", "Tab"].includes(event.key) || event.isComposing) return

    const item = this.#visibleMenu?.querySelector("[aria-selected]")
    if (item) this.#choose(event, item)
  }

  #chooseWithPointer = (event) => {
    const item = event.target.closest?.(".lexxy-prompt-menu__item")
    if (item && this.#visibleMenu?.contains(item)) this.#choose(event, item)
  }

  #choose(event, item) {
    const action = item.querySelector("[data-notes-prompt]")
    if (!action || !this.#editor) return

    event.preventDefault()
    event.stopImmediatePropagation()
    this.#removeTrigger(action.dataset.trigger)
    this.dispatch("chosen", { detail: { action, editor: this.#editor, element: this.editorElement } })
    this.#runBlockAction(action.dataset)
  }

  #removeTrigger(trigger) {
    this.#editor.update(() => {
      const selection = Lexical.$getSelection()
      const node = selection?.anchor?.getNode()
      if (!node?.getTextContent) return

      const offset = selection.anchor.offset
      const start = node.getTextContent().slice(0, offset).lastIndexOf(trigger)
      if (start < 0) return

      selection.setTextNodeRange(node, start, node, offset)
      selection.removeText()
    }, { discrete: true })
  }

  #runBlockAction({ notesPrompt, command, html }) {
    if (notesPrompt !== "block") return

    if (command) {
      this.#editor.update(() => this.#editor.dispatchCommand(command))
    } else if (html) {
      this.editorElement.contents.insertHtml(html)
    }
  }

  get #visibleMenu() {
    return document.querySelector(".lexxy-prompt-menu--visible")
  }

  get #editor() {
    return this.editorElement?.editor
  }

  get #content() {
    return this.editorElement?.querySelector(".lexxy-editor__content")
  }
}
