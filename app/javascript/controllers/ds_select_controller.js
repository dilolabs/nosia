// Gives every .ds-select the Nosia list instead of the browser's, where CSS alone cannot style it
// (browsers without `appearance: base-select`). The native <select> stays in the form, hidden, and
// keeps submitting, validating and firing "change"; a button and a listbox popover stand in for it.
// The words are the select's own options and label.
//
//   <select class="ds-select" data-controller="ds-select">…</select>
import { Controller } from "@hotwired/stimulus"

const supportsCustomSelect = () =>
  CSS.supports("appearance", "base-select") && !document.documentElement.hasAttribute("data-select-fallback")

export default class extends Controller {
  connect() {
    if (supportsCustomSelect() || this.element.multiple || this.element.size > 1) return

    this.uid = `${this.element.id || "ds-select"}-${Math.random().toString(36).slice(2, 8)}`
    this.trigger = this.#buildTrigger()
    this.list = this.#buildList()
    this.element.classList.add("ds-select-native")
    this.element.tabIndex = -1
    this.element.setAttribute("aria-hidden", "true")
    this.element.after(this.trigger, this.list)

    this.sync = () => this.#syncTrigger()
    this.place = () => this.#position()
    this.element.addEventListener("change", this.sync)
    this.element.addEventListener("focus", this.focusTrigger = () => this.trigger.focus())
    this.element.form?.addEventListener("reset", this.reset = () => requestAnimationFrame(this.sync))
    this.observer = new MutationObserver(this.sync)
    this.observer.observe(this.element, { attributes: true, attributeFilter: [ "disabled", "aria-invalid" ], childList: true, subtree: true })
    this.list.addEventListener("toggle", event => this.#toggled(event))
    this.#followProgrammaticChanges()
    this.#syncTrigger()
  }

  disconnect() {
    if (!this.trigger) return

    this.observer.disconnect()
    this.element.removeEventListener("change", this.sync)
    this.element.removeEventListener("focus", this.focusTrigger)
    this.element.form?.removeEventListener("reset", this.reset)
    this.#stopFollowing()
    delete this.element.value
    delete this.element.selectedIndex
    this.label?.removeEventListener("click", this.labelClick)
    this.trigger.remove()
    this.list.remove()
    this.element.classList.remove("ds-select-native")
    this.element.removeAttribute("tabindex")
    this.element.removeAttribute("aria-hidden")
    this.trigger = null
  }

  #buildTrigger() {
    const trigger = document.createElement("button")
    trigger.type = "button"
    trigger.className = [ ...this.element.classList ].filter(name => name.startsWith("ds-select")).concat("ds-select-trigger").join(" ")
    trigger.setAttribute("aria-haspopup", "listbox")
    trigger.setAttribute("aria-expanded", "false")
    trigger.setAttribute("aria-controls", `${this.uid}-list`)
    const describedBy = this.element.getAttribute("aria-describedby")
    if (describedBy) trigger.setAttribute("aria-describedby", describedBy)
    const labelled = this.element.labels?.[0]
    if (labelled) {
      labelled.id ||= `${this.uid}-label`
      trigger.id = `${this.uid}-trigger`
      trigger.setAttribute("aria-labelledby", `${labelled.id} ${trigger.id}`)
      this.label = labelled
      this.labelClick = event => { event.preventDefault(); trigger.focus() }
      labelled.addEventListener("click", this.labelClick)
    } else if (this.element.getAttribute("aria-label")) {
      trigger.setAttribute("aria-label", this.element.getAttribute("aria-label"))
    }
    if (this.element.title) trigger.title = this.element.title
    trigger.append(Object.assign(document.createElement("span"), { className: "ds-select-value" }))
    trigger.addEventListener("click", () => this.#open())
    trigger.addEventListener("keydown", event => this.#triggerKey(event))
    return trigger
  }

  // Scripts that set select.value directly fire no event; mirror those writes on the button too.
  #followProgrammaticChanges() {
    for (const property of [ "value", "selectedIndex" ]) {
      const native = Object.getOwnPropertyDescriptor(HTMLSelectElement.prototype, property)
      const sync = this.sync
      Object.defineProperty(this.element, property, {
        configurable: true,
        get() { return native.get.call(this) },
        set(next) { native.set.call(this, next); sync() }
      })
    }
  }

  #buildList() {
    const list = document.createElement("div")
    list.id = `${this.uid}-list`
    list.className = "ds-select-list"
    list.setAttribute("popover", "auto")
    list.setAttribute("role", "listbox")
    list.tabIndex = -1
    list.addEventListener("keydown", event => this.#listKey(event))
    list.addEventListener("click", event => {
      const option = event.target.closest("[role=option]")
      if (option && option.getAttribute("aria-disabled") !== "true") this.#choose(option)
    })
    list.addEventListener("pointermove", event => {
      const option = event.target.closest("[role=option]")
      if (option) this.#activate(option, { scroll: false })
    })
    return list
  }

  #renderOptions() {
    this.list.replaceChildren()
    const labelledBy = this.trigger.getAttribute("aria-labelledby")
    if (labelledBy) this.list.setAttribute("aria-labelledby", labelledBy.split(" ")[0])
    let index = 0
    for (const child of this.element.children) {
      if (child.tagName === "OPTGROUP") {
        const group = Object.assign(document.createElement("div"), { className: "ds-select-group" })
        group.setAttribute("role", "group")
        const heading = Object.assign(document.createElement("div"), { className: "ds-select-group-label", textContent: child.label })
        heading.id = `${this.uid}-group-${index}`
        group.setAttribute("aria-labelledby", heading.id)
        group.append(heading, ...[ ...child.children ].map(option => this.#optionNode(option, index++)))
        this.list.append(group)
      } else if (child.tagName === "OPTION") {
        this.list.append(this.#optionNode(child, index++))
      }
    }
  }

  #optionNode(option, index) {
    const node = Object.assign(document.createElement("div"), { className: "ds-select-option", id: `${this.uid}-option-${index}` })
    node.setAttribute("role", "option")
    node.setAttribute("aria-selected", String(option.selected))
    node.dataset.index = String(option.index)
    if (option.disabled || option.parentElement?.disabled) node.setAttribute("aria-disabled", "true")
    node.append(Object.assign(document.createElement("span"), { textContent: option.textContent.trim() }))
    if (option.getAttribute("aria-label")) node.setAttribute("aria-label", option.getAttribute("aria-label"))
    return node
  }

  #syncTrigger() {
    if (!this.trigger) return

    const selected = this.element.selectedOptions[0]
    this.trigger.querySelector(".ds-select-value").textContent = selected ? selected.textContent.trim() : ""
    this.trigger.disabled = this.element.disabled
    const invalid = this.element.getAttribute("aria-invalid")
    invalid ? this.trigger.setAttribute("aria-invalid", invalid) : this.trigger.removeAttribute("aria-invalid")
  }

  #open() {
    if (this.trigger.disabled || this.list.matches(":popover-open")) return

    this.#renderOptions()
    this.list.showPopover()
  }

  #close({ focus = true } = {}) {
    if (this.list.matches(":popover-open")) this.list.hidePopover()
    if (focus) this.trigger.focus()
  }

  #toggled(event) {
    const open = event.newState === "open"
    this.trigger.setAttribute("aria-expanded", String(open))
    if (open) {
      this.#position()
      window.addEventListener("scroll", this.place, true)
      window.addEventListener("resize", this.place)
      this.list.focus({ preventScroll: true })
      this.#activate(this.list.querySelector("[aria-selected=true]") || this.#options()[0])
    } else {
      this.#stopFollowing()
      this.list.removeAttribute("aria-activedescendant")
    }
  }

  #stopFollowing() {
    window.removeEventListener("scroll", this.place, true)
    window.removeEventListener("resize", this.place)
  }

  #position() {
    const box = this.trigger.getBoundingClientRect()
    const gap = 6
    this.list.style.minInlineSize = `${box.width}px`
    const height = this.list.offsetHeight
    const below = window.innerHeight - box.bottom
    const top = below < height + gap && box.top > below ? box.top - height - gap : box.bottom + gap
    const left = Math.min(box.left, window.innerWidth - this.list.offsetWidth - 8)
    this.list.style.insetBlockStart = `${Math.max(8, top)}px`
    this.list.style.insetInlineStart = `${Math.max(8, left)}px`
  }

  #options() {
    return [ ...this.list.querySelectorAll("[role=option]:not([aria-disabled=true])") ]
  }

  #activate(option, { scroll = true } = {}) {
    if (!option) return

    this.list.querySelector(".is-active")?.classList.remove("is-active")
    option.classList.add("is-active")
    this.list.setAttribute("aria-activedescendant", option.id)
    if (scroll) option.scrollIntoView({ block: "nearest" })
  }

  #choose(option) {
    const index = Number(option.dataset.index)
    if (this.element.selectedIndex !== index) {
      this.element.selectedIndex = index
      this.element.dispatchEvent(new Event("input", { bubbles: true }))
      this.element.dispatchEvent(new Event("change", { bubbles: true }))
    }
    this.#syncTrigger()
    this.#close()
  }

  #triggerKey(event) {
    if ([ "ArrowDown", "ArrowUp", "Enter", " " ].includes(event.key)) {
      event.preventDefault()
      this.#open()
    }
  }

  #listKey(event) {
    const options = this.#options()
    const active = this.list.querySelector(".is-active")
    const index = options.indexOf(active)
    const moves = { ArrowDown: index + 1, ArrowUp: index - 1, Home: 0, End: options.length - 1, PageDown: index + 5, PageUp: index - 5 }

    if (event.key in moves) {
      event.preventDefault()
      this.#activate(options[Math.min(Math.max(moves[event.key], 0), options.length - 1)])
    } else if (event.key === "Enter" || event.key === " ") {
      event.preventDefault()
      if (active) this.#choose(active)
    } else if (event.key === "Escape") {
      event.preventDefault()
      this.#close()
    } else if (event.key === "Tab") {
      this.#close({ focus: false })
    } else if (event.key.length === 1 && !event.ctrlKey && !event.metaKey && !event.altKey) {
      this.#typeAhead(event.key, options, index)
    }
  }

  #typeAhead(character, options, index) {
    clearTimeout(this.typeTimer)
    this.typed = (this.typed || "") + character.toLocaleLowerCase()
    this.typeTimer = setTimeout(() => { this.typed = "" }, 600)
    const ordered = options.slice(index + 1).concat(options.slice(0, index + 1))
    this.#activate(ordered.find(option => option.textContent.trim().toLocaleLowerCase().startsWith(this.typed)))
  }
}
