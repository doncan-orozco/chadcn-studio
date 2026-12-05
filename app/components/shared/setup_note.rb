# frozen_string_literal: true

# One line saying a feature is not set up in this studio. It stands where the way to use the feature would be (under
# Create theme on home, under the h1 on New theme), so the user learns it before looking for a field that is not there.
# Static text at page load, so a plain paragraph; renders nothing without a text. `muted:` gives it the tone of a list's hint.
class Components::Shared::SetupNote < Components::Base
  def initialize(text:, muted: false, **attrs)
    @text = text
    @muted = muted
    @attrs = attrs
  end

  def view_template
    p(**mix({ class: [ "text-sm", tone ], data: { testid: "setup-note" } }, @attrs)) { @text } if @text
  end

  private

  def tone = @muted ? "text-muted-foreground" : "text-foreground/70"
end
