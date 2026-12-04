# frozen_string_literal: true

# One theme variable in the words of someone tuning it: what it colors, and its value as the hex they would type. Shared by the editor
# groups and the theme page so both say the same thing; the values themselves come from the wrapped theme (theme-science R1).
# `label`, `hex` and `readable` stay class methods for callers with a value but no theme (the Advanced override placeholder).
class Themes::Presenter::Variable < Core::Presenter::Base
  # What each variable colors; the CSS name is a hover title in the editor and sits beside the label only on the theme page.
  LABELS = {
    "background" => "Page background", "foreground" => "Page text", "primary" => "Brand color", "primary-foreground" => "Text on brand color",
    "destructive" => "Destructive color", "border" => "Borders", "input" => "Input borders", "ring" => "Focus ring", "sidebar-border" => "Sidebar borders", "sidebar-ring" => "Sidebar focus ring", "radius" => "Corner radius"
  }.freeze
  # Variables that come as a surface and its text: "card" is the background, "card-foreground" the text on it.
  SURFACE_NAMES = { "card" => "Card", "popover" => "Popover", "secondary" => "Secondary", "muted" => "Muted", "accent" => "Accent", "sidebar" => "Sidebar",
                    "sidebar-primary" => "Sidebar brand", "sidebar-accent" => "Sidebar accent" }.freeze

  # Said in the Dark row of a variable that only the light palette carries (the radius), so a blank is never mistaken for a failed load.
  SAME_AS_LIGHT = "Same as light"

  private_constant :LABELS, :SURFACE_NAMES, :SAME_AS_LIGHT

  # One mode's line of a row, ready to print: what it says, its hover titles and how its swatch is painted and named.
  ModeValue = Data.define(:mode, :caption, :text, :title, :style, :swatch_label, :swatch_title)

  Row = Data.define(:name, :label, :light, :light_style, :light_readable, :dark, :dark_style, :dark_readable) do
    # Light, then dark.
    def values
      [ mode_value(mode: "light", stored: light, style: light_style, readable: light_readable),
        mode_value(mode: "dark", stored: dark, style: dark_style, readable: dark_readable) ]
    end

    private

    # The hex as a person types it (the stored value when it is not a color); the title carries the CSS name, with the stored
    # value after it when the text shows something else.
    def mode_value(mode:, stored:, style:, readable:)
      caption = mode.capitalize
      term = "#{caption} #{name}"
      ModeValue.new(mode:, caption:, text: readable || stored, title: readable ? "#{term}: #{stored}" : term, style:, swatch_label: "#{caption} #{label}", swatch_title: term)
    end
  end

  # "Card text" for card-foreground, "Chart color 3" for chart-3; the CSS name when nothing better is known.
  def self.label(variable)
    LABELS.fetch(variable) do
      stem = variable.delete_suffix("-foreground")
      chart_number = variable[/\Achart-(\d)\z/, 1]
      next "Chart color #{chart_number}" if chart_number

      surface = SURFACE_NAMES[stem]
      next variable unless surface

      "#{surface} #{stem == variable ? 'background' : 'text'}"
    end
  end

  # The hex a person would type for an oklch value; nil when hex cannot say it (translucent, or not a color such as a radius).
  def self.hex(value)
    color = color(value)
    color.to_hex if color && !color.alpha
  end

  # The parsed color of a value; nil when it is not a color (a radius).
  def self.color(value)
    Themes::Oklch.parse(value)
  rescue Themes::Oklch::Invalid
    nil
  end
  private_class_method :color

  # What a person who works in hex reads for a value: the hex, with the opacity beside it when the color is translucent
  # ("#ffffff at 10% opacity"); nil when the value is not a color (a radius).
  def self.readable(value)
    color = color(value) or return
    color.alpha ? "#{color.to_hex} at #{format('%g', color.alpha.round(1))}% opacity" : color.to_hex
  end

  # One row per variable, in the order given.
  def rows(variables) = variables.map { |variable| row(variable) }

  def row(variable)
    Row.new(name: "--#{variable}", label: self.class.label(variable), light: light[variable], light_style: swatch(light[variable]), light_readable: self.class.readable(light[variable]),
            dark: dark[variable] || SAME_AS_LIGHT, dark_style: swatch(dark[variable]), dark_readable: self.class.readable(dark[variable]))
  end

  private

  def swatch(value) = Themes::Presenter::Card.swatch_style(value)
end
