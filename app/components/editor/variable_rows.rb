# frozen_string_literal: true

# The variables of a group, named in the user's words (the CSS name on hover), with their light and dark values as hex (the
# stored oklch on hover), stacked so a long value wraps inside the panel instead of running past it; replaced by the derivation
# stream.
class Components::Editor::VariableRows < Components::Base
  def initialize(rows:)
    @rows = rows
  end

  def view_template
    ul(class: "space-y-2 text-xs", data: { testid: "variable-rows" }) do
      @rows.each { |row| variable(row) }
    end
  end

  private

  def variable(row)
    li(class: "min-w-0 space-y-1") do
      div { span(class: "font-medium", title: row.name) { row.label } }
      div(class: "grid min-w-0 gap-1 text-muted-foreground") do
        row.values.each { |value| mode_line(value) }
      end
    end
  end

  # The text stays selectable so it can be copied.
  def mode_line(value)
    span(class: "flex min-w-0 items-start gap-1") do
      span(class: "w-9 shrink-0 font-sans") { value.caption }
      swatch(value)
      span(class: "min-w-0 font-mono break-all select-all text-foreground", data: { value: value.mode }, title: value.title) { value.text }
    end
  end

  def swatch(value)
    return span(class: "size-4") unless value.style

    span(class: "size-4 rounded-sm border", style: value.style, title: value.swatch_title, role: "img", aria: { label: value.swatch_label })
  end
end
