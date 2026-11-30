# frozen_string_literal: true

# A one-button POST form that carries a signed token (Undo after a delete).
class Components::Themes::UndoButton < Components::Base
  include Phlex::Rails::Helpers::FormAuthenticityToken

  def initialize(action:, token:, label: "Undo")
    @action = action
    @token = token
    @label = label
  end

  def view_template
    form(action: @action, method: "post") do
      input(type: "hidden", name: "authenticity_token", value: form_authenticity_token)
      input(type: "hidden", name: "token", value: @token)
      render Chadcn::Button.new(type: "submit", variant: "outline", size: "sm", data: { testid: "undo-delete" }) { @label }
    end
  end
end
