# frozen_string_literal: true

# One line saying a feature is not set up in this studio. It stands where the way to use the feature would be (under
# Create theme on home, under the h1 on New theme), so the user learns it before looking for a field that is not there.
# Static text at page load, so a plain paragraph; renders nothing without a text.
class Components::Shared::SetupNote < Components::Base
  def initialize(text:, **attrs)
    @text = text
    @attrs = attrs
  end

  def view_template
    p(**mix({ class: "text-sm text-foreground/70", data: { testid: "setup-note" } }, @attrs)) { @text } if @text
  end
end
