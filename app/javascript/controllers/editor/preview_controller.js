import { Controller } from "@hotwired/stimulus"

// The live preview of the theme editor (stimulus R14, theme-science R6). At the first edit it reveals the "Unsaved changes" marker the view rendered hidden,
// drops Save's `data-quiet` and gives Export's trigger `data-dirty`, so Save takes the primary look (a Turbo snapshot keeps all
// three as the DOM holds them, so a restored dirty editor still says so). Otherwise
// only sets CSS custom properties on the preview root and toggles its `dark` class: while a slider moves it formats
// ONE oklch string from L, C and H (or one rem length);
// everything else (foregrounds, ring, charts...) arrives from the server as a whole palette after the slider is released.
// Wrapper of the editor: the preview root is a target, the toolbar form posts the inputs to /derivations.
const DECIMALS = 3
// How long the status keeps saying what the last save kept before it reads only "Saved".
const SAVED_DETAIL_MS = 10000
const formatNumber = (value) => Number(Number(value).toFixed(DECIMALS)).toString()

export default class extends Controller {
  static targets = ["root", "palette", "primaryField", "radiusField", "lightness", "chroma", "hue", "radius", "form", "derive", "refresh", "unsaved", "saved", "savedDetail", "save", "export"]
  static values = { mode: { type: String, default: "light" } }

  connect() {
    this.saving = false
  }

  disconnect() {
    clearTimeout(this.savedDetailTimer)
    cancelAnimationFrame(this.animationFrame)
    this.animationFrame = null
    this.pendingChannel = null
    this.palette = null
    this.applied = null
  }

  // The palette source (server-rendered, replaced by the derivation stream) holds both modes' variables.
  paletteTargetConnected(element) {
    try {
      this.palette = { light: JSON.parse(element.dataset.light), dark: JSON.parse(element.dataset.dark) }
    } catch {
      return
    }
    this.#apply()
  }

  // Export is the page's primary while the theme is saved (the default look); once the editor is dirty it goes outline and Save takes
  // the primary. The publication stream replaces the Export host, so a fresh trigger asks where the editor stands.
  exportTargetConnected(element) {
    if (this.hasUnsavedTarget && !this.unsavedTarget.hidden) element.dataset.dirty = ""
  }

  // What the last save kept, rendered after "Saved": it leaves after a while. A Turbo snapshot that still holds it starts the wait again.
  savedDetailTargetConnected(element) {
    clearTimeout(this.savedDetailTimer)
    this.savedDetailTimer = setTimeout(() => element.remove(), SAVED_DETAIL_MS)
  }

  savedDetailTargetDisconnected() {
    clearTimeout(this.savedDetailTimer)
  }

  modeValueChanged() {
    this.#apply()
  }

  // `chadcn--slider:value-change`: the slider moved, nothing is requested.
  slide(event) {
    this.markDirty()
    this.pendingChannel = event.params.channel
    this.animationFrame ||= requestAnimationFrame(() => {
      this.animationFrame = null
      this.#flush()
    })
  }

  // `chadcn--slider:value-commit` and field `change`: the inputs are final, ask the server to derive. A keyboard step
  // announces the commit before the slider has written its new value, so the request waits for the next frame.
  commit() {
    this.markDirty()
    cancelAnimationFrame(this.animationFrame)
    this.animationFrame = requestAnimationFrame(() => {
      this.animationFrame = null
      this.#flush()
      if (this.saving) return
      this.dispatch("change", { detail: { mode: this.modeValue } })
      this.formTarget.requestSubmit(this.deriveTarget)
    })
  }

  // `submit` of the editor form: Save wins over a derivation. The blur that a click on Save causes commits a field and asks for
  // a derivation one frame later; submitted after the Save click, it would replace the Save in flight. So a Save writes the
  // pending preview into the hidden inputs now and drops the pending request (and the later ones, the page is leaving).
  beforeSubmit(event) {
    if (!this.hasSaveTarget || event.submitter !== this.saveTarget) return
    this.saving = true
    cancelAnimationFrame(this.animationFrame)
    this.animationFrame = null
    this.#flush()
  }

  // `turbo:submit-end` of the editor form: a Save that did not succeed (a transport error) leaves the editor on the page,
  // free to derive again. A successful Save keeps the flag until the redirected page replaces this controller.
  afterSubmit(event) {
    const { success, formSubmission } = event.detail
    if (!success && this.hasSaveTarget && formSubmission?.submitter === this.saveTarget) this.saving = false
  }

  // Enter in an override field confirms it (the field's `change` posts) instead of submitting the Save form.
  confirm(event) {
    event.target.dispatchEvent(new Event("change", { bubbles: true }))
  }

  // The editor now differs from the stored theme: Save loses its quiet look, reveal the "Unsaved changes" marker the view rendered hidden and hide the
  // "Saved" marker the view rendered visible (both sit in the toolbar's status region, so the change is announced).
  // Native `input`/`change` of the form's fields call it; sliders and the picker write hidden inputs, so they call it too.
  markDirty() {
    if (this.hasUnsavedTarget) this.unsavedTarget.hidden = false
    if (this.hasSavedTarget) this.savedTarget.hidden = true
    if (this.hasSaveTarget) delete this.saveTarget.dataset.quiet
    if (this.hasExportTarget) this.exportTarget.dataset.dirty = ""
  }

  // `chadcn--switch:checked-change`: the dark switch of the editor toggles the preview root only.
  mode(event) {
    this.modeValue = event.detail.checked ? "dark" : "light"
  }

  // `editor--color:picked`: a color chosen in the picker or typed as hex; the server converts it and keeps the hex.
  pick(event) {
    this.markDirty()
    this.primaryFieldTarget.value = event.detail.primary
    this.#setVariable("--primary", event.detail.primary)
    if (this.saving) return
    this.dispatch("change", { detail: { mode: this.modeValue } })
    this.formTarget.requestSubmit(this.refreshTarget)
  }

  #flush() {
    const channel = this.pendingChannel
    this.pendingChannel = null
    if (channel === "radius") this.#previewRadius()
    else if (channel) this.#previewPrimary()
  }

  #previewPrimary() {
    if (!this.hasLightnessTarget || !this.hasChromaTarget || !this.hasHueTarget) return
    const color = `oklch(${formatNumber(this.#sliderValue(this.lightnessTarget))} ${formatNumber(this.#sliderValue(this.chromaTarget))} ${formatNumber(this.#sliderValue(this.hueTarget))})`
    this.primaryFieldTarget.value = color
    this.#setVariable("--primary", color)
  }

  #previewRadius() {
    if (!this.hasRadiusTarget) return
    const radius = `${formatNumber(this.#sliderValue(this.radiusTarget))}rem`
    this.radiusFieldTarget.value = radius
    this.#setVariable("--radius", radius)
  }

  #sliderValue(slider) {
    return slider.querySelector("[role=slider]").getAttribute("aria-valuenow")
  }

  #apply() {
    if (!this.palette || !this.hasRootTarget) return
    const dark = this.modeValue === "dark"
    this.rootTarget.classList.toggle("dark", dark)
    const variables = this.palette[dark ? "dark" : "light"]
    ;(this.applied || []).filter((name) => !(name in variables)).forEach((name) => this.rootTarget.style.removeProperty(name))
    Object.entries(variables).forEach(([name, value]) => this.#setVariable(name, value))
    this.applied = Object.keys(variables)
  }

  #setVariable(name, value) {
    this.rootTarget.style.setProperty(name, value)
  }
}
