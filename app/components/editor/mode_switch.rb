# frozen_string_literal: true

# Previews the dark palette of the theme: the gem's switch tells the preview controller, which toggles `.dark` on the preview
# root only. It sits on the preview tab strip under its visible label "Dark preview", so it is never confused with the
# studio's own appearance in the header, and an "On" badge shows while it is on, holding its space so nothing shifts.
class Components::Editor::ModeSwitch < Components::Base
  def view_template
    div(class: "group/mode flex min-h-6 items-center gap-2", data: { testid: "preview-mode" }) do
      render Chadcn::Switch.new(id: "preview-dark", class: Components::Editor::HitArea::SWITCH, data: { action: "chadcn--switch:checked-change->editor--preview#mode", testid: "preview-dark" })
      render Chadcn::Label.new(html_for: "preview-dark", class: "min-h-6") { "Dark preview" }
      whitespace
      render Chadcn::Badge.new(variant: "secondary", class: "invisible group-has-[[aria-checked=true]]/mode:visible", aria: { hidden: "true" }, data: { testid: "dark-preview-badge" }) { "On" }
    end
  end
end
