# frozen_string_literal: true

class Views::Pages::Home < Views::Base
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
      render Components::Shared::SetupNote.new(text: @presenter.setup_note, muted: true)
    end
  end

  def your_themes
    section(class: "space-y-3") do
      h2(class: "text-lg font-semibold tracking-tight") { "Your themes" }
      p(class: "text-sm text-muted-foreground") { "Open a theme to edit or rename it. Use Export to download it, add it to your app or share it with a link." }
      ul(class: "space-y-2", aria: { label: "Your themes" }) do
        @presenter.cards.each do |card|
          li(class: "flex items-center gap-2") do
            render Components::Themes::Row.new(card: card)
            render Components::Editor::ExportDialog.new(presenter: card.sharing, compact: true)
            render Components::Themes::DeleteButton.new(theme_id: card.id, label: card.delete_label, size: "sm", variant: "ghost")
          end
        end
      end
    end
  end
end
