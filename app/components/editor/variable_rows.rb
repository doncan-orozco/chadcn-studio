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
        value("light", row, row.light, row.light_style, row.light_readable)
        value("dark", row, row.dark, row.dark_style, row.dark_readable)
      end
    end
  end

  # The hex as a person types it (the stored value when it is not a color); the CSS name and the oklch the theme stores are the
  # hover title. The text stays selectable so it can be copied.
  def value(mode, row, text, style, readable)
    term = "#{mode.capitalize} #{row.name}"
    span(class: "flex min-w-0 items-start gap-1") do
      span(class: "w-9 shrink-0 font-sans") { mode.capitalize }
      swatch(style, name: "#{mode.capitalize} #{row.label}", title: term)
      span(class: "min-w-0 font-mono break-all select-all text-foreground", data: { value: mode }, title: readable ? "#{term}: #{text}" : term) { readable || text }
    end
  end

  def swatch(style, name:, title:)
    return span(class: "size-4") unless style

    span(class: "size-4 rounded-sm border", style: style, title: title, role: "img", aria: { label: name })
  end
end
