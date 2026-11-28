# frozen_string_literal: true

class Views::Themes::New < Views::Base
  include Phlex::Rails::Helpers::ContentFor

  PRIMARY_EXAMPLE = "#1d4ed8"
  private_constant :PRIMARY_EXAMPLE

  def initialize(theme, intake:)
    @theme = theme
    @intake = intake
  end

  def view_template
    content_for(:title, Core::Presenter::Base.document_title("New theme"))
    div(class: "mx-auto max-w-xl space-y-6 p-6") do
      h1(class: "text-2xl font-semibold tracking-tight") { "New theme" }
      render Components::Shared::SetupNote.new(text: @intake.setup_note)
      render Chadcn::Card.new do |card|
        card.header do
          card.title { "Name and brand color" }
          card.description { "The rest of the palette is derived from the brand color." }
        end
        card.content { render Views::Themes::New::Form.new(@theme, primary_example: PRIMARY_EXAMPLE) }
      end
      describe_card if @intake.configured?
    end
  end

  private

  def describe_card
    render Chadcn::Card.new(id: "describe") do |card|
      card.header do
        card.title { @intake.title }
        card.description { @intake.description }
      end
      card.content { render Components::Editor::GenerationPanel.new(panel: @intake, primary: true) }
    end
  end
end
