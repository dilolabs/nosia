import { Controller } from "@hotwired/stimulus"

// Search in the conversation palette (chats/_history_items). Typing filters conversations by title and
// account, hides empty date groups and shows the empty message; ArrowDown/ArrowUp move through the visible
// results and Enter opens the active one. Words come from the page, never from here.
//
//   <div data-controller="history-palette">
//     <input data-history-palette-target="query" data-action="input->history-palette#filter keydown->history-palette#navigate">
//     <section data-history-palette-target="group"> … <a data-history-palette-target="item">…</a> … </section>
//     <p data-history-palette-target="empty" hidden>…</p>
//   </div>
export default class extends Controller {
  static targets = [ "query", "group", "item", "empty", "noHistory" ]

  filter() {
    const words = this.queryTarget.value.trim().toLocaleLowerCase().split(/\s+/).filter(Boolean)
    this.itemTargets.forEach(item => {
      const text = `${item.textContent} ${item.dataset.historySearchAccount || ""}`.toLocaleLowerCase()
      item.closest("li").hidden = !words.every(word => text.includes(word))
    })
    this.#updateEmptyState()
    this.#activate(this.visibleItems[0], { scroll: false })
  }

  itemTargetDisconnected(item) {
    if (!this.element.isConnected || !this.hasQueryTarget || item.isConnected) return

    this.#updateEmptyState()
    if (this.active === item) this.#activate(this.visibleItems[0], { scroll: false })
    if (document.activeElement === document.body && this.queryTarget.checkVisibility()) {
      this.queryTarget.focus({ preventScroll: true })
    }
  }

  navigate(event) {
    const items = this.visibleItems
    if (!items.length) return

    const index = items.indexOf(this.active)
    if (event.key === "ArrowDown" || event.key === "ArrowUp") {
      event.preventDefault()
      const step = event.key === "ArrowDown" ? 1 : -1
      const next = index === -1 ? (step === 1 ? 0 : items.length - 1) : (index + step + items.length) % items.length
      this.#activate(items[next], { scroll: true })
    } else if (event.key === "Enter" && this.active) {
      event.preventDefault()
      this.active.click()
    }
  }

  get visibleItems() {
    return this.itemTargets.filter(item => !item.closest("li").hidden)
  }

  #updateEmptyState() {
    this.groupTargets.forEach(group => { group.hidden = !group.querySelector("li:not([hidden])") })
    if (this.hasEmptyTarget) this.emptyTarget.hidden = this.itemTargets.length === 0 || this.visibleItems.length > 0
    if (this.hasNoHistoryTarget) this.noHistoryTarget.hidden = this.itemTargets.length > 0
  }

  #activate(item, { scroll }) {
    this.itemTargets.forEach(element => element.classList.toggle("is-active", element === item))
    this.active = item
    if (item && scroll) item.scrollIntoView({ block: "nearest" })
  }
}
