import { Controller } from "@hotwired/stimulus"
import { Lexical } from "lexxy"

// Document-style writing around the Lexxy editor: Enter from the title, the "/" block menu,
// a floating toolbar on text selection and a "+" affordance beside the current block.
//
// Lexxy 0.9 opens, filters and positions prompt menus, but splices editor templates inside
// the current paragraph and cannot replace multi-character triggers. This controller
// chooses the item itself in the capture phase, before Lexical or Lexxy see the key.
export default class extends Controller {
  static targets = [ "toolbar", "plus", "turnTrigger", "turnMenu", "linkForm", "linkInput" ]

  connect() {
    this.editorElement = this.element.querySelector("lexxy-editor")
    document.addEventListener("keydown", this.#chooseWithKey, true)
    document.addEventListener("click", this.#chooseWithPointer, true)
    document.addEventListener("selectionchange", this.#placeToolbar)
  }

  disconnect() {
    document.removeEventListener("keydown", this.#chooseWithKey, true)
    document.removeEventListener("click", this.#chooseWithPointer, true)
    document.removeEventListener("selectionchange", this.#placeToolbar)
  }

  enterBody(event) {
    if (event.isComposing) return

    event.preventDefault()
    this.#content?.focus()
  }

  format(event) {
    const command = event.currentTarget.dataset.command
    this.#editor?.update(() => this.#editor.dispatchCommand(command))
    this.#closeMenus()
  }

  keepSelection(event) {
    // The link field needs focus; every other toolbar control keeps the text selection.
    if (!event.target.closest("input")) event.preventDefault()
  }

  toggleTurnInto() {
    const open = this.turnMenuTarget.hidden
    this.turnMenuTarget.hidden = !open
    this.turnTriggerTarget.setAttribute("aria-expanded", open)
  }

  openLink() {
    // The URL field takes focus, so remember the text selection to link.
    this.linkSelection = this.#editor?.getEditorState().read(() => Lexical.$getSelection()?.clone())
    this.linkFormTarget.hidden = false
    this.keepToolbar = true
    this.linkInputTarget.value = ""
    this.linkInputTarget.focus()
  }

  applyLink(event) {
    event.preventDefault()
    const url = this.linkInputTarget.value.trim()
    const selection = this.linkSelection
    this.closeLink()
    if (!url || !selection) return

    this.#editor.update(() => Lexical.$setSelection(selection.clone()), { discrete: true })
    this.editorElement.contents.createLinkWithSelectedText(url)
  }

  closeLink() {
    this.linkFormTarget.hidden = true
    this.keepToolbar = false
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

  // -- Floating toolbar -------------------------------------------------------

  #closeMenus() {
    if (this.hasTurnMenuTarget) {
      this.turnMenuTarget.hidden = true
      this.turnTriggerTarget.setAttribute("aria-expanded", "false")
    }
  }

  #placeToolbar = () => {
    if (!this.hasToolbarTarget || this.keepToolbar) return

    const selection = document.getSelection()
    const inside = selection.rangeCount > 0 && !selection.isCollapsed &&
      this.#content?.contains(selection.anchorNode) && this.#content.contains(selection.focusNode)
    // Small screens keep the docked Formatting toolbar instead.
    if (!inside || window.matchMedia("(max-width: 40rem)").matches) {
      this.toolbarTarget.hidden = true
      this.#closeMenus()
      return
    }

    const word = selection.getRangeAt(0).getBoundingClientRect()
    this.toolbarTarget.hidden = false
    const bar = this.toolbarTarget.getBoundingClientRect()
    const left = Math.min(Math.max(8, word.left + word.width / 2 - bar.width / 2), window.innerWidth - bar.width - 8)
    const top = word.top - bar.height - 8 < 8 ? word.bottom + 8 : word.top - bar.height - 8
    this.toolbarTarget.style.left = `${left}px`
    this.toolbarTarget.style.top = `${top}px`
  }

  get #editor() {
    return this.editorElement?.editor
  }

  get #content() {
    return this.editorElement?.querySelector(".lexxy-editor__content")
  }
}
