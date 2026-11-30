export function confirmWithDialog(message, id = "app-confirmation") {
  const dialog = document.getElementById(id)
  if (!dialog || dialog.open) return Promise.resolve(false)

  dialog.returnValue = ""
  dialog.querySelector("[data-confirmation-message]").textContent = message
  return new Promise(resolve => {
    dialog.addEventListener("close", () => resolve(dialog.returnValue === "confirm"), { once: true })
    dialog.showModal()
  })
}
