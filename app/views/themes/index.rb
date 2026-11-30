# frozen_string_literal: true

class Views::Themes::Index < Views::Base
  include Phlex::Rails::Helpers::ContentFor
  include Phlex::Rails::Helpers::FormAuthenticityToken

  def initialize(presenter)
    @presenter = presenter
  end

  def view_template
    content_for(:title, @presenter.document_title)
    div(class: "mx-auto max-w-6xl space-y-6 p-6") do
      header(class: "flex items-center justify-between gap-4") do
        div do
          h1(class: "text-2xl font-semibold tracking-tight") { @presenter.title }
          p(class: "text-muted-foreground") { @presenter.summary }
        end
        div(class: "flex items-center gap-2") do
          render Components::Editor::DescribeLink.new if @presenter.describable?
          render Chadcn::Button.new(as_child: :a, href: new_theme_path, variant: @presenter.new_theme_variant) { "New theme" }
        end
      end

      deleted_status
      @presenter.empty? ? empty : cards
    end
  end

  private

  # The one confirmation of a delete (no toast says it too): it names the theme, offers Undo and stays until the next visit.
  def deleted_status
    return unless @presenter.deleted?

    div(class: "flex items-center justify-between gap-3 rounded-md border bg-muted px-3 py-2 text-sm") do
      p(role: "status", data: { testid: "deleted-status" }) { @presenter.deleted }
      undo_button if @presenter.undo?
    end
  end

  def undo_button
    form(action: restorations_path, method: "post") do
      input(type: "hidden", name: "authenticity_token", value: form_authenticity_token)
      input(type: "hidden", name: "token", value: @presenter.undo_token)
      render Chadcn::Button.new(type: "submit", variant: "outline", size: "sm", data: { testid: "undo-delete" }) { "Undo" }
    end
  end

  def cards
    ul(class: "grid gap-4 sm:grid-cols-2 lg:grid-cols-3", aria: { label: "Themes" }) do
      @presenter.cards.each { |card| li { render Views::Themes::Index::Card.new(card) } }
    end
  end

  def empty
    render Chadcn::Empty.new do |empty|
      empty.header do
        empty.title { "No themes yet" }
        empty.description { "Pick a primary color and get a whole theme." }
      end
    end
  end
end
