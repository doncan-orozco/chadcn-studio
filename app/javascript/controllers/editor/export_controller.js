import { Controller } from "@hotwired/stimulus"

// The export dialog's feedback: copies the import command and says so on the button for a moment, and notes that a
// download was started (the browser gives no finish event for one) and keeps saying so until the dialog closes or
// another download starts. The labels come from the view. Around the whole dialog, it also picks where the dialog starts.
export default class extends Controller {
  static targets = ["source", "button", "status", "downloadStatus", "afterDownload"]
  static values = { copiedLabel: String, downloadedLabel: String, resetMs: { type: Number, default: 2000 } }

  #timer = null
  #downloadFrame = null
  #originalLabel = null

  connect() {
    if (this.hasButtonTarget) this.#originalLabel = this.buttonTarget.textContent // a draft's body has downloads but no Copy button
    if (this.hasAfterDownloadTarget) this.afterDownloadTarget.hidden = true // a restored snapshot never starts revealed
  }

  disconnect() {
    cancelAnimationFrame(this.#downloadFrame)
    this.#downloadFrame = null
    if (this.hasDownloadStatusTarget) this.downloadStatusTarget.textContent = ""
    if (this.hasAfterDownloadTarget) this.afterDownloadTarget.hidden = true
    this.#restore()
  }

  // The dialog would focus its first control that is not a link, here Publish or Unpublish; it starts on the marked one
  // instead. The content is portaled to <body>, out of any target's reach, so it is found by the dialog's id. With nothing
  // marked, the dialog keeps its own choice.
  focusStart(event) {
    const start = document.getElementById(event.params.dialogId)?.querySelector("[data-export-start]")
    if (!start) return

    event.preventDefault()
    start.focus({ preventScroll: true })
  }

  async copy() {
    try {
      await navigator.clipboard.writeText(this.sourceTarget.textContent.trim())
    } catch {
      return // The clipboard is blocked here; the command stays selectable in the block, and no confirmation is claimed.
    }
    this.#confirm()
  }

  downloaded() {
    if (!this.hasDownloadStatusTarget) return

    if (this.hasAfterDownloadTarget) this.afterDownloadTarget.hidden = false
    cancelAnimationFrame(this.#downloadFrame)
    this.downloadStatusTarget.textContent = "" // Cleared first so a repeat download is announced again.
    this.#downloadFrame = requestAnimationFrame(() => {
      this.#downloadFrame = null
      if (this.hasDownloadStatusTarget) this.downloadStatusTarget.textContent = this.downloadedLabelValue
    })
  }

  #confirm() {
    clearTimeout(this.#timer)
    this.buttonTarget.textContent = this.copiedLabelValue
    this.statusTarget.textContent = this.copiedLabelValue
    this.#timer = setTimeout(() => this.#restore(), this.resetMsValue)
  }

  #restore() {
    clearTimeout(this.#timer)
    this.#timer = null
    if (this.hasStatusTarget) this.statusTarget.textContent = ""
    if (this.#originalLabel !== null && this.hasButtonTarget) this.buttonTarget.textContent = this.#originalLabel
  }
}
