// Fills the composer with a suggested question; the words come from the button's data, never from here.
//
//   <div data-controller="prompt-suggestions">
//     <lexxy-editor …></lexxy-editor>
//     <button data-action="prompt-suggestions#use" data-prompt-suggestions-text-param="…">…</button>
//   </div>
import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  use({ params: { text } }) {
    const editor = this.element.querySelector("lexxy-editor")
    if (!editor || !text) return

    const paragraph = document.createElement("p")
    paragraph.textContent = text
    editor.value = paragraph.outerHTML
    editor.focus()
  }
}
