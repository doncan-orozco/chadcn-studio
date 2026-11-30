import { Controller } from "@hotwired/stimulus"

// Gives a `chadcn--slider` thumb a spoken value (`aria-valuetext`): the raw `aria-valuenow` (0.488) is not what the label
// of a brand channel means (49%), so a screen reader or a voice user hears the domain value. Mirrors the slider as it moves;
// shows the same words in an optional readout target; owns nothing else (the preview and derivation controllers listen to the same events).
export default class extends Controller {
  static targets = ["slider", "readout"]
  static values = { scale: { type: Number, default: 1 }, digits: { type: Number, default: 0 }, unit: String, describedby: String }

  connect() {
    // The thumb is built by the slider, so the hint that explains it is linked here.
    if (this.describedbyValue) this.#thumb?.setAttribute("aria-describedby", this.describedbyValue)
    this.#speak(this.#thumb?.getAttribute("aria-valuenow"))
  }

  // `chadcn--slider:value-change`: the slider moved.
  mirror(event) {
    this.#speak(event.detail.value[0])
  }

  get #thumb() {
    return this.sliderTarget.querySelector("[role=slider]")
  }

  #speak(value) {
    const thumb = this.#thumb
    if (!thumb || value === null || value === undefined || value === "") return

    const spoken = Number((Number(value) * this.scaleValue).toFixed(this.digitsValue))
    const words = `${spoken}${this.unitValue}`
    thumb.setAttribute("aria-valuetext", words)
    // An optional readout beside the label says the same words.
    if (this.hasReadoutTarget) this.readoutTarget.textContent = words
  }
}
