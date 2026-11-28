# frozen_string_literal: true

# One muted line saying describing a theme is not set up in this studio. It stands where the way to describe would be
# (under Create theme on home, under the h1 on New theme), so the user learns it before looking for a field that is not there.
class Components::Editor::SetupNote < Components::Base
  def initialize(text:)
    @text = text
  end

  def view_template
    p(role: "status", class: "text-sm text-muted-foreground") { @text } if @text
  end
end
