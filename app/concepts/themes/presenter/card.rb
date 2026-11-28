# frozen_string_literal: true

# A theme as a card of the list: its name, age and a strip of the colors that tell themes apart.
class Themes::Presenter::Card < Core::Presenter::Base
  SWATCHES = %w[primary secondary accent chart-1 chart-2 chart-3 chart-4 chart-5].freeze

  Swatch = Data.define(:name, :style)

  # The one place a color becomes a `style` value: re-spelled from a parsed oklch, nil for anything that is not a color.
  def self.swatch_style(value)
    "background-color: #{Themes::Oklch.parse(value)}"
  rescue Themes::Oklch::Invalid
    nil
  end

  # A chip whose stored value is not a color is left out instead of failing the whole list.
  def swatches
    @swatches ||= SWATCHES.filter_map do |name|
      style = self.class.swatch_style(light[name])
      Swatch.new(name:, style:) if style
    end
  end

  # `base_url` is where the public export URLs point: the controller knows it, the card only carries it.
  def initialize(theme, base_url:, fresh_ids: [])
    super(theme)
    @base_url = base_url
    @fresh = fresh_ids.include?(id)
  end

  def fresh? = @fresh

  # Turbo reuses a hover's prefetch for the click, so the server would never see the opening that clears New.
  def edit_link_data = fresh? ? { turbo_prefetch: "false" } : {}

  # What the row's Export dialog shows: the same presenter the editor's dialog takes.
  def sharing = Exports::Presenter::Sharing.new(__getobj__, base_url: @base_url)

  def edit_path = helpers.edit_theme_path(__getobj__)
  def created_label = "Created #{created_at.to_date.to_fs(:long)}"
  def status_label = published? ? "Published" : "Not published"
  def badge_variant = published? ? "default" : "secondary"
  def swatches_label = "#{name} color swatches"
  def edit_text = "Edit or rename"
  # Starts with the visible text so the accessible name contains the label (WCAG 2.5.3).
  def edit_label = "#{edit_text} #{name}"
  # The delete trigger's accessible name, the dialog title and the confirm: one string that starts with the visible "Delete" (WCAG 2.5.3).
  def delete_label = "Delete #{name}"
end
