// Bind requestHTML on the Sources workspace to navigate to HTML after a retry submission.
import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  requestHTML(event) {
    const form = event.target
    const { fetchOptions } = event.detail

    if (form instanceof HTMLFormElement && this.element.contains(form) && form.matches("form[data-source-retry]") && fetchOptions.method.toUpperCase() === "POST") {
      fetchOptions.headers.Accept = "text/html, application/xhtml+xml"
    } else if (form instanceof HTMLFormElement && form.hasAttribute("hidden") && fetchOptions.method.toUpperCase() === "DELETE") {
      const matchesSource = Array.from(this.element.querySelectorAll('a[data-turbo-method="delete"]'))
        .some(link => link.href === form.action)

      if (matchesSource) fetchOptions.headers.Accept = "text/html, application/xhtml+xml"
    }
  }
}
