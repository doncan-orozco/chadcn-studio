# frozen_string_literal: true

class Views::Pages::Home < Views::Base
  ROW_LINK = "flex min-h-8 min-w-0 flex-1 items-center gap-3 rounded-md px-2 text-sm font-medium hover:bg-accent focus-visible:ring-[3px] focus-visible:ring-ring/50 focus-visible:outline-none"

  def initialize(presenter)
    @presenter = presenter
  end

  def view_template
    div(class: "mx-auto max-w-2xl space-y-6 p-8") do
      div(class: "space-y-2") do
        h1(class: "text-2xl font-semibold tracking-tight") { "Chadcn Studio" }
        p(class: "text-muted-foreground") { @presenter.intro }
      end
      actions
      your_themes unless @presenter.empty?
    end
  end

  private

  # Right under the intro, whatever the list length: Create theme is the one default button; the header nav carries the browsing.
  def actions
    div(class: "space-y-3") do
      div(class: "flex flex-wrap items-center gap-3") do
        render Chadcn::Button.new(as_child: :a, href: new_theme_path) { "Create theme" }
        render Components::Editor::DescribeLink.new if @presenter.describable?
      end
      render Components::Shared::SetupNote.new(text: @presenter.setup_note)
    end
  end

  def your_themes
    section(class: "space-y-3") do
      h2(class: "text-lg font-semibold tracking-tight") { "Your themes" }
      p(class: "text-sm text-muted-foreground") { "Open a theme to edit or rename it. Use Export to download it, add it to your app or share it with a link." }
      ul(class: "space-y-2", aria: { label: "Your themes" }) do
        @presenter.cards.each do |card|
          li(class: "flex items-center gap-2") do
            theme_row(card)
            render Components::Editor::ExportDialog.new(presenter: card.sharing, compact: true)
            render Components::Themes::DeleteButton.new(theme_id: card.id, label: card.delete_label, size: "sm", variant: "ghost")
          end
        end
      end
    end
  end

  # The row's link opens the editor: a swatch, the name, a Published badge when shared, one cue (Edit or rename), a chevron. The name is plain so the cue is the only one. Export sits beside it, never inside it.
  def theme_row(card)
    a(href: card.edit_path, class: ROW_LINK, data: card.edit_link_data) do
      span(class: "size-4 shrink-0 rounded-full border", style: card.swatches.find { |swatch| swatch.name == "primary" }&.style, aria: { hidden: "true" })
      span(class: "flex-1", data: { link_name: true }) { card.name }
      render Chadcn::Badge.new(variant: card.badge_variant, data: { testid: "row-published" }) { card.status_label } if card.published?
      span(class: "text-sm text-foreground/70") { card.edit_text }
      span(class: "text-muted-foreground after:content-['›']", aria: { hidden: "true" })
    end
  end
end
