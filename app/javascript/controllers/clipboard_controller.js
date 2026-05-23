import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["label", "source"]
  static values = {
    text: String,
    successLabel: { type: String, default: "Copiado" },
    errorLabel: { type: String, default: "No se pudo copiar" }
  }

  connect() {
    this.defaultLabel = this.hasLabelTarget ? this.labelTarget.textContent : ""
  }

  disconnect() {
    clearTimeout(this.resetTimer)
  }

  async copy(event) {
    event.preventDefault()
    const text = this.hasSourceTarget ? this.sourceText() : this.textValue
    if (!text) return

    const copied = await this.writeText(text)
    this.updateLabel(copied ? this.successLabelValue : this.errorLabelValue)
  }

  async paste(event) {
    event.preventDefault()
    if (!this.hasSourceTarget) return

    const pastedText = await this.readText()
    if (!pastedText) {
      this.updateLabel(this.errorLabelValue)
      return
    }

    if ("value" in this.sourceTarget) {
      this.sourceTarget.value = pastedText
    } else {
      this.sourceTarget.textContent = pastedText
    }

    this.sourceTarget.dispatchEvent(new Event("input", { bubbles: true }))
    this.updateLabel(this.successLabelValue)
  }

  sourceText() {
    return this.sourceTarget.value || this.sourceTarget.textContent || ""
  }

  async writeText(text) {
    if (navigator.clipboard?.writeText) {
      try {
        await navigator.clipboard.writeText(text)
        return true
      } catch (_error) {
      }
    }

    const textarea = document.createElement("textarea")
    textarea.value = text
    textarea.setAttribute("readonly", "")
    textarea.style.position = "absolute"
    textarea.style.left = "-9999px"
    document.body.appendChild(textarea)
    textarea.select()

    const copied = document.execCommand("copy")
    textarea.remove()
    return copied
  }

  async readText() {
    if (navigator.clipboard?.readText) {
      try {
        return await navigator.clipboard.readText()
      } catch (_error) {
        return ""
      }
    }

    return ""
  }

  updateLabel(label) {
    if (!this.hasLabelTarget) return

    this.labelTarget.textContent = label
    clearTimeout(this.resetTimer)
    this.resetTimer = setTimeout(() => {
      this.labelTarget.textContent = this.defaultLabel
    }, 2000)
  }
}