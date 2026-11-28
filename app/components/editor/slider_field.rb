# frozen_string_literal: true

# A labelled `Chadcn::Slider` wired to the preview controller: `value-change` while it moves (live preview, no request),
# `value-commit` on release (derivation request).
class Components::Editor::SliderField < Components::Base
  # How a thumb says its value: the slider value times `scale`, rounded to `digits`, followed by `unit` (0.488 as "48.8%").
  # With `readout` the same words also sit beside the label and follow the thumb.
  Speech = Data.define(:scale, :digits, :unit, :readout) do
    def initialize(scale: 1, digits: 0, unit: "", readout: false) = super

    def data
      { controller: "editor--slider-speech", editor__slider_speech_scale_value: scale, editor__slider_speech_digits_value: digits, editor__slider_speech_unit_value: unit }
    end

    # Mirrors Number(x.toFixed(digits)) in slider_speech_controller.js.
    def say(value)
      spoken = (value * scale).round(digits)
      "#{spoken == spoken.floor ? spoken.to_i : spoken}#{unit}"
    end
  end
  ACTIONS = {
    live: "chadcn--slider:value-change->editor--preview#slide chadcn--slider:value-commit->editor--preview#commit",
    commit: "chadcn--slider:value-commit->editor--preview#commit"
  }.freeze
  MIRROR = "chadcn--slider:value-change->editor--slider-number#mirror"
  SPEAK = "chadcn--slider:value-change->editor--slider-speech#mirror"
  DETACHED_FORM_SUFFIX = "-number-form"

  def initialize(id:, label:, value:, min:, max:, step:, channel: nil, live: true, name: nil, unit: nil, speak: nil, ends: nil, hint: nil)
    raise ArgumentError, "speak: and unit: are exclusive (a unit already speaks its value)" if speak && unit
    raise ArgumentError, "hint: needs speak: (the speech controller links it to the thumb)" if hint && !speak

    @id = id
    @label = label
    @channel = channel
    @live = live
    @unit = unit
    @speak = speak
    @ends = ends
    @hint = hint
    @value = value.is_a?(Float) && value == value.floor ? value.to_i : value
    @range = { min: min, max: max, step: step }
    @slider = { default_value: [ @value ], name: name, **@range }
  end

  def view_template
    return div(class: "grid min-w-0 gap-2", data: speech_data) { field } if @speak
    return field unless @unit

    div(class: "grid min-w-0 gap-2", data: { controller: "editor--slider-number", editor__slider_number_unit_value: @unit }) { field }
  end

  private

  def field
    div(class: "grid min-w-0 gap-2") do
      label_text
      div(class: "flex min-w-0 items-center gap-3") do
        render Chadcn::Slider.new(id: @id, label: @label, thumb_class: Components::Editor::HitArea::THUMB, class: "min-w-0 flex-1 #{Components::Editor::HitArea::THUMB_TRACK}", aria: { labelledby: "#{@id}-label" }, data: slider_attributes, **@slider)
        number_box if @unit
      end
      end_labels
      hint
    end
  end

  def label_text
    div(class: "flex items-baseline gap-1 text-sm font-medium") do
      span(id: "#{@id}-label") { @label }
      speech_readout if @speak&.readout
      next unless @unit

      output(for: "#{@id}-number", aria: { live: "off" }, data: { editor__slider_number_target: "readout", testid: "#{@id}-value" }) { "#{@value}#{@unit}" }
    end
  end

  # What each end of the track means, for a slider whose numbers say little by themselves.
  def end_labels
    return unless @ends

    div(class: "flex justify-between text-xs text-muted-foreground", aria: { hidden: "true" }, data: { testid: "#{@id}-ends" }) { @ends.each { |text| span { text } } }
  end

  def hint
    p(id: hint_id, class: "text-xs text-muted-foreground") { @hint } if @hint
  end

  def hint_id = ("#{@id}-hint" if @hint)

  def speech_data = @speak.data.merge(editor__slider_speech_describedby_value: hint_id)

  def speech_readout
    output(for: @id, aria: { live: "off" }, data: { editor__slider_speech_target: "readout", testid: "#{@id}-value" }) { @speak.say(@value) }
  end

  # Kept out of the editor form (`form:` names no form): a stored radius off the box's step grid (0.625rem) would fail the
  # browser's step validation and block Save. The slider and the hidden `radiusField` carry the value that is posted.
  def number_box
    render Chadcn::Input.new(
      id: "#{@id}-number", type: "number", default_value: @value, class: "w-20 shrink-0", form: "#{@id}#{DETACHED_FORM_SUFFIX}", aria: { label: "#{@label} in #{@unit}" },
      data: { editor__slider_number_target: "input", action: "input->editor--slider-number#preview change->editor--slider-number#type blur->editor--slider-number#type keydown.enter->editor--slider-number#type", testid: "#{@id}-number" }, **@range
    )
  end

  def slider_attributes
    attributes = { editor__slider_number_target: ("slider" if @unit), editor__slider_speech_target: ("slider" if @speak), testid: @id,
                   action: [ ACTIONS.fetch(@live ? :live : :commit), (MIRROR if @unit), (SPEAK if @speak) ].compact.join(" ") }
    return attributes unless @channel

    attributes.merge(editor__preview_target: @channel, editor__preview_channel_param: @channel)
  end
end
