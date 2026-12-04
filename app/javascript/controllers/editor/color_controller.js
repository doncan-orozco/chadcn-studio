import { Controller } from "@hotwired/stimulus"
import { formatHex } from "culori"

// The brand color as a hex, nothing else (theme-science R6): the picker and the Hex field show the current primary and
// announce a chosen or typed color as "#rrggbb"; the server converts it to oklch and derives the palette. Six typed digits
// apply at once, three (also the start of six) on Enter or blur; the color sent last is not sent again by the same controller.
const HEX = /^#?([0-9a-f]{6}|[0-9a-f]{3})$/i
const SIX_DIGITS = /^#?[0-9a-f]{6}$/i

const normalize = (text) => {
  const digits = HEX.exec(text.trim())?.[1]
  if (!digits) return null
  return `#${(digits.length === 3 ? [...digits].map((digit) => digit + digit).join("") : digits).toLowerCase()}`
}

const completeHex = (text) => (SIX_DIGITS.test(text.trim()) ? normalize(text) : null)

export default class extends Controller {
  static targets = ["input", "hex", "error"]
  static values = { primary: String, sent: Boolean }

  // A server render shows a color the server already has, so Enter on it changes nothing. Markup a color was sent from
  // (`sent`, kept by a Turbo snapshot) does not prove its derivation arrived, so that controller starts empty.
  connect() {
    this.leaving = false
    this.announced = this.sentValue ? null : this.hexTarget.defaultValue
  }

  primaryValueChanged() {
    const hex = formatHex(this.primaryValue)
    if (hex) this.inputTarget.value = hex
  }

  // The Hex field is rendered by the server with the exact hex the person typed (rounding through oklch would lose it), so
  // the picker follows the primary and the field is only written here by what the person does.
  pick() {
    this.hexTarget.value = this.inputTarget.value
    this.#invalid(false)
    this.#announce(this.inputTarget.value)
  }

  // Every keystroke: a partial value waits without an error, and the text under the caret is never rewritten.
  draftHex() {
    this.#invalid(false)

    const hex = completeHex(this.hexTarget.value)
    if (!hex) return

    this.inputTarget.value = hex
    this.#announce(hex)
  }

  // A cleared field is not an error, it changes nothing.
  typeHex() {
    if (this.hexTarget.value.trim() === "") return this.#invalid(false)

    const hex = normalize(this.hexTarget.value)
    this.#invalid(!hex)
    if (!hex) return

    this.hexTarget.value = hex
    this.inputTarget.value = hex
    this.#announce(hex)
  }

  // `turbo:submit-end` of any form: a derivation that did not land (422, a transport error, a pick dropped by a failed Save)
  // leaves its color free to be applied again.
  settle({ detail: { success } }) {
    if (!success) this.announced = null
  }

  // `turbo:before-cache`: the page is about to be replaced. Taking the focused Hex field away with it fires its `change`
  // after Turbo has aborted the derivation in flight (`settle`), so nothing is sent from here on.
  leave() {
    this.leaving = true
  }

  // The color applied last is shown from the DOM (the Hex field's default, the primary value), so a Turbo-restored
  // controller reads it back (stimulus R8). What was already sent is this instance's memory only: a restored controller
  // starts empty (see connect), so Enter or blur can apply the shown color again if its derivation never arrived (stimulus R3).
  #announce(hex) {
    if (this.leaving || hex === this.announced) return
    this.announced = hex
    this.sentValue = true
    this.hexTarget.defaultValue = hex
    this.primaryValue = hex // the picker follows it now and after a restore (primaryValueChanged -> formatHex)
    this.dispatch("picked", { detail: { primary: hex } })
  }

  #invalid(invalid) {
    this.errorTarget.hidden = !invalid
    this.hexTarget.setAttribute("aria-invalid", String(invalid))
  }
}
