# frozen_string_literal: true

# The variables of a group with their light and dark values as hex (the stored oklch on hover), stacked so a long value wraps
# inside the popover instead of running past it; replaced by the derivation stream.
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
      div(class: "flex flex-wrap items-baseline gap-x-2") do
        span(class: "font-medium") { row.label }
        span(class: "font-mono text-muted-foreground") { row.name }
      end
      div(class: "grid min-w-0 gap-1 text-muted-foreground") do
        value("light", "Light #{row.name}", row.light, row.light_style, row.light_readable)
        value("dark", "Dark #{row.name}", row.dark, row.dark_style, row.dark_readable)
      end
    end
  end

  # The hex as a person types it (the stored value when it is not a color, like the radius); the oklch the theme stores is the
  # hover title. The text stays selectable so it can be copied.
  def value(mode, label, text, style, readable)
    span(class: "flex min-w-0 items-start gap-1") do
      span(class: "w-9 shrink-0 font-sans") { mode.capitalize }
      swatch(style, label)
      span(class: "min-w-0 font-mono break-all select-all text-foreground", data: { value: mode }, title: readable ? "#{label}: #{text}" : label) { readable || text }
    end
  end

  def swatch(style, label)
    return span(class: "size-4") unless style

    span(class: "size-4 rounded-sm border", style: style, title: label, role: "img", aria: { label: label })
  end
end
