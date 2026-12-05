# frozen_string_literal: true

# The row's link opens the editor: a swatch, the name, a Published badge when shared, one cue (Edit or rename), a chevron. The name is plain so the cue is the only one. Export sits beside it, never inside it.
# It has a stable id per theme so a Turbo Stream can replace it when the theme is published or unpublished from the row's Export dialog.
class Components::Themes::Row < Components::Base
  ROW_LINK = "flex min-h-8 min-w-0 flex-1 items-center gap-3 rounded-md px-2 text-sm font-medium hover:bg-accent focus-visible:ring-[3px] focus-visible:ring-ring/50 focus-visible:outline-none"

  def self.dom_id(theme_id) = "theme-row-#{theme_id}"

  # `attrs` reach the link; its id and href stay the row's own.
  def initialize(card:, **attrs)
    @card = card
    @attrs = attrs
  end

  def view_template
    a(**mix({ class: ROW_LINK, data: @card.edit_link_data }, @attrs), id: self.class.dom_id(@card.id), href: @card.edit_path) do
      span(class: "size-4 shrink-0 rounded-full border", style: @card.swatches.find { |swatch| swatch.name == "primary" }&.style, aria: { hidden: "true" })
      span(class: "flex-1", data: { link_name: true }) { @card.name }
      render Chadcn::Badge.new(variant: @card.badge_variant, data: { testid: "row-published" }) { @card.status_label } if @card.published?
      span(class: "text-sm text-foreground/70") { @card.edit_text }
      span(class: "text-muted-foreground after:content-['›']", aria: { hidden: "true" })
    end
  end
end
