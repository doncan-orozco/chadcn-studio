# frozen_string_literal: true

# The editor page of a theme: its groups, the preview pages, the variables the preview root carries and any failures.
class Themes::Presenter::Editor < Core::Presenter::Base
  RADIUS = /\A\d+(?:\.\d+)?rem\z/
  private_constant :RADIUS

  Page = Data.define(:key, :label, :view_class, :presenter)

  # A derivation that is not saved yet, shown with the same groups and variables as a saved theme.
  def self.derived(payload)
    new(Theme.new(light: payload[:palette].root, dark: payload[:palette].dark, inputs: payload[:inputs].deep_stringify_keys))
  end

  # What the save that led here kept, in words; nil on any other visit.
  attr_reader :saved_summary

  # `failures` are the errors of a rejected derivation: a hash of field => messages or a list of messages.
  def initialize(theme, failures: nil, saved_summary: nil)
    super(theme)
    @failures = failures
    @saved_summary = saved_summary
  end

  def groups = @groups ||= Themes::Presenter::Group.all(__getobj__)

  def group(key) = groups.find { |group| group.key == key }

  def pages
    @pages ||= Views::Previews::PAGES.map do |key, (view_class, presenter_class)|
      Page.new(key: key, label: key.humanize, view_class: view_class, presenter: presenter_class.new)
    end
  end

  def first_page = pages.first.key

  # The "Describe a theme" panel of the sidebar; nil in a studio that cannot generate, where someone tuning a theme has no use for the setup line.
  def generation_panel
    panel = Generations::Presenter::Panel.for(__getobj__)
    panel if panel.configured?
  end

  # CSS custom properties of a mode, only values that parse as a color or a rem length: they end up in a `style` attribute.
  def variables(mode)
    palette = mode == "dark" ? dark : light
    palette.each_with_object({}) do |(name, value), result|
      safe = safe_value(name, value)
      result["--#{name}"] = safe if safe
    end
  end

  def palette_json = { light: variables("light"), dark: variables("dark") }

  def failures
    own = errors.full_messages
    posted = case @failures
    when Hash then @failures.flat_map { |field, messages| Array(messages).map { |message| "#{field}: #{message}" } }
    else Array(@failures)
    end
    own + posted
  end

  def failed? = failures.any?

  def primary = group("brand").primary
  def primary_hex = group("brand").hex
  def tint = group("brand").tint
  def radius = light["radius"].to_s

  def save_path = helpers.theme_path(__getobj__)
  def derivations_path = helpers.derivations_path
  def refresh_path = helpers.derivations_path(controls: 1)
  # The heading names the stored theme: a rename that was rejected stays in the field, not in the heading, until Save succeeds.
  def title = "Edit #{persisted? ? name_in_database : name}"

  private

  def safe_value(name, value)
    return value.to_s if name == "radius" && RADIUS.match?(value.to_s)

    Themes::Oklch.parse(value).to_s
  rescue Themes::Oklch::Invalid
    nil
  end
end
