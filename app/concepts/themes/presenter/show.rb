# frozen_string_literal: true

# A theme's palette, light and dark side by side, one row per variable; `sections` lists the brand variables first because they are what
# people look up.
class Themes::Presenter::Show < Core::Presenter::Base
  Section = Data.define(:heading, :slug, :rows)

  def initialize(theme, fresh: false)
    super(theme)
    @fresh = fresh
  end

  def sections
    brand, other = variables.partition { |variable| Themes::Presenter::Group.brand?(variable) }
    [ section("Brand", "brand", brand), section("Everything else", "other", other) ]
  end

  def title = name
  def edit_path = helpers.edit_theme_path(__getobj__)

  # Turbo reuses a hover's prefetch for the click, so the server would never see the opening that clears New.
  def edit_link_data = @fresh ? { turbo_prefetch: "false" } : {}

  def delete_label = "Delete #{name}"
  def summary = "#{published? ? 'Published' : 'Not published'}, #{variables.size} variables."

  private

  def variables = Chadcn::Theme::REQUIRED + Chadcn::Theme::ROOT_ONLY

  def rows_by_variable
    @rows_by_variable ||= variables.zip(Themes::Presenter::Variable.new(__getobj__).rows(variables)).to_h
  end

  def section(heading, slug, names)
    Section.new(heading: heading, slug: slug, rows: rows_by_variable.values_at(*names))
  end
end
