// Configure your import map in config/importmap.rb. Read more: https://github.com/rails/importmap-rails
import { Turbo } from "@hotwired/turbo-rails"
import { confirmWithDialog } from "controllers/confirmation_dialog"
import "controllers"
import "flowbite"
import "lexxy"

// Turbo keeps the originating form and its scoped confirmation message.
Turbo.config.forms.confirm = async (message, form) => {
  const sourceDialog = form.getAttribute("method")?.toLowerCase() === "delete" &&
    document.getElementById("source-delete-confirmation")
  const dialogId = form.dataset.confirmationDialog || sourceDialog?.id
  const confirmed = await confirmWithDialog(message, dialogId)
  if (!confirmed && form.hidden && form.parentElement === document.body) form.remove()
  return confirmed
}

// The route progress bar appears as soon as a visit feels slow, not after half a second.
Turbo.config.drive.progressBarDelay = 250

// A submit button that waits more than a blink shows the design-system spinner (.ds-btn[aria-busy]).
// Buttons with data-turbo-submits-with keep their own busy label.
document.addEventListener("turbo:submit-start", ({ detail: { formSubmission } }) => {
  const button = formSubmission.submitter
  if (!button?.matches(".ds-btn") || button.dataset.turboSubmitsWith) return
  button.busyTimer = setTimeout(() => button.setAttribute("aria-busy", "true"), 150)
})

document.addEventListener("turbo:submit-end", ({ detail: { formSubmission } }) => {
  const button = formSubmission.submitter
  if (!button) return
  clearTimeout(button.busyTimer)
  button.removeAttribute("aria-busy")
})

// Entrance motion (.ds-stagger) plays only while a page arrives; afterwards the page is "settled"
// so live replacements and morph refreshes appear in place.
let settleTimer
const settle = () => {
  clearTimeout(settleTimer)
  settleTimer = setTimeout(() => document.documentElement.dataset.settled = "", 800)
}
document.addEventListener("turbo:before-render", ({ detail }) => {
  if (detail.renderMethod !== "morph") delete document.documentElement.dataset.settled
})
document.addEventListener("turbo:load", settle)

document.addEventListener("turbo:before-cache", () => {
  document.querySelectorAll("dialog.ds-confirmation[open]")
    .forEach(dialog => dialog.close("cancel"))
})
