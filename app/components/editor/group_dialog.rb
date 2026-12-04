# frozen_string_literal: true

# A sidebar entry that opens its group's inputs: a non-modal `Chadcn::Dialog` (a bottom sheet below `sm`, top right from
# `sm` to `md`, over the sidebar column from `md` up, so the preview stays in sight) whose content is force-mounted into the
# editor form, so a closed group keeps its fields and the stream can reach them.
class Components::Editor::GroupDialog < Components::Base
  CONTAINER = "#editor-panels"
  # The trigger button is the `group/menu-button`. Hovered, active or open (the selected group) it paints --sidebar-accent,
  # where muted text is under 4.5:1, so its sublabel takes the accent foreground; sibling entries stay muted.
  SUBLABEL = "truncate text-xs text-muted-foreground group-hover/menu-button:text-sidebar-accent-foreground " \
             "group-data-[active=true]/menu-button:text-sidebar-accent-foreground " \
             "group-data-[state=open]/menu-button:text-sidebar-accent-foreground"
  # The exact values sit behind a native disclosure that must look like one: a bordered row that lights on hover, a chevron
  # that turns when it opens and the focus ring the rest of the editor uses.
  DISCLOSURE = "flex min-h-8 cursor-pointer list-none items-center justify-between gap-2 rounded-md border px-3 py-1 text-sm font-medium " \
               "hover:bg-accent hover:text-accent-foreground focus-visible:border-ring focus-visible:ring-[3px] focus-visible:ring-ring/50 " \
               "focus-visible:outline-none [&::-webkit-details-marker]:hidden"
  TINT_SPEECH = Components::Editor::SliderField::Speech.new(scale: 100, unit: "%", readout: true)
  TINT_HINT = "How much of your brand color the backgrounds and borders pick up. In light mode, the page and cards stay white " \
              "up to #{(::Themes::Service::Harmony::SURFACE_TINT_START * 100).round}% and take the color above it."
  # From `md` up: `w-72` and `left-0` mirror the Groups sidebar column. `top-auto` leaves the fixed panel at its static position
  # in `#editor-panels`, so it starts below the toolbar and the error list however tall they are. The height cap's 18rem reserve
  # only covers the header, a toolbar of at most two rows and the list as capped by `ErrorList`: a third toolbar row pushes the
  # panel's bottom past the viewport.
  PANEL = "data-[state=closed]:hidden max-sm:top-auto max-sm:bottom-0 max-sm:left-0 max-sm:max-w-none max-sm:translate-x-0 max-sm:translate-y-0 " \
          "max-sm:rounded-b-none max-h-[85svh] overflow-y-auto [&>*]:min-w-0 sm:top-24 sm:right-4 sm:left-auto sm:max-w-sm sm:translate-x-0 sm:translate-y-0 " \
          "md:top-auto md:right-auto md:left-0 md:max-h-[calc(100svh-18rem)] md:w-72 md:max-w-72 md:p-4"

  def initialize(group:)
    @group = group
  end

  def view_template
    return inline_brand if @group.key == "brand"

    render Chadcn::Sidebar::MenuItem.new do
      render Chadcn::Dialog.new(id: @group.panel_id, modal: false) do
        render Chadcn::Dialog::Trigger.new(as_child: Chadcn::Sidebar::MenuButton.new(id: @group.trigger_id, size: "lg", class: "group/menu-button", data: { testid: @group.panel_id })) { entry }
        render Chadcn::Dialog::Portal.new(force_mount: true, container: CONTAINER) { panel }
      end
    end
  end

  private

  # The brand color is the first thing a person changes, so it is never behind a click: its swatch and sliders sit open at
  # the top of the sidebar, under the same ids the streams update.
  def inline_brand
    section(class: "grid gap-3 border-b p-2", aria: { labelledby: "#{@group.panel_id}-heading" }, data: { testid: "#{@group.panel_id}-panel" }) do
      h2(id: "#{@group.panel_id}-heading", class: "text-sm font-medium") { @group.label }
      div(class: "flex items-center gap-2 text-xs text-muted-foreground") do
        span(id: @group.swatch_id, class: "contents") { render Components::Editor::BrandSwatch.new(group: @group) }
        p(id: @group.summary_id, class: "truncate") { @group.summary }
      end
      div(id: @group.controls_id) { render Components::Editor::BrandControls.new(group: @group) }
      p(class: "text-xs text-foreground/70", data: { testid: "brand-live-note" }) { "Changes show live; Save keeps them." }
      details(class: "group text-sm") do
        summary(class: DISCLOSURE) do
          plain "All brand colors (light and dark)"
          render Chadcn::Icon.new(:chevron_down, class: "size-4 shrink-0 transition-transform group-open:rotate-180")
        end
        rows
      end
    end
  end

  def entry
    span(class: "grid flex-1 text-left leading-tight") do
      span(class: "truncate font-medium") { @group.label }
      span(id: @group.summary_id, class: SUBLABEL) { @group.summary }
    end
  end

  def panel
    render Chadcn::Dialog::Content.new(class: PANEL, close_class: Components::Editor::HitArea::CLOSE, data: { testid: "#{@group.panel_id}-panel" }) do
      render Chadcn::Dialog::Header.new do
        render(Chadcn::Dialog::Title.new { @group.label })
        render(Chadcn::Dialog::Description.new { @group.description })
      end
      body
    end
  end

  def body
    case @group.key
    when "surfaces" then surfaces
    when "radius" then radius
    when "dark" then render Components::Editor::ModeSwitch.new
    when "advanced" then advanced
    else rows
    end
  end

  # The filter sits outside the stream target, so a derivation never clears what was typed; the controller re-applies it to the
  # rows the stream brings in.
  def advanced
    div(data: { controller: "editor--variable-filter", editor__variable_filter_empty_label_value: Components::Editor::VariableFilter::EMPTY }) do
      render Components::Editor::VariableFilter.new
      div(id: @group.controls_id) { render Components::Editor::AdvancedOverrides.new(group: @group) }
    end
  end

  # Surfaces lead with the way to an exact color: the sliders only tint, so the person who wants one border color need not scroll past them.
  def surfaces
    advanced_link
    render Components::Editor::SliderField.new(id: "neutral-tint", label: "Neutral tint", value: @group.tint, min: 0, max: 1, step: 0.05, live: false, name: "theme[inputs][tint]",
                                               speak: TINT_SPEECH, ends: [ "Gray", "Brand color" ], hint: TINT_HINT)
    rows_list
    all_values_link
  end

  def radius
    render Components::Editor::SliderField.new(id: "radius", label: "Corner radius", value: @group.radius_rem, min: 0, max: 1.5, step: 0.05, channel: "radius", unit: "rem")
    all_values_link
  end

  def rows
    rows_list
    advanced_link
    all_values_link
  end

  def rows_list = div(id: @group.rows_id) { render Components::Editor::VariableRows.new(rows: @group.rows) }

  # The rows only show values; setting one exactly happens in Advanced. This closes the panel and opens that group's.
  def advanced_link
    return unless @group.pinnable?

    p(class: "flex flex-wrap items-center gap-x-2 py-2 text-xs text-muted-foreground", data: { controller: "editor--panel-link", editor__panel_link_trigger_id_value: @group.advanced_trigger_id, editor__panel_link_focus_id_value: Components::Editor::VariableFilter::ID }) do
      span { "For an exact color, such as a border, use Advanced" }
      render Chadcn::Dialog::Close.new(as_child: Chadcn::Button.new(variant: "outline", size: "sm", data: { action: "click->editor--panel-link#open", testid: "open-advanced" })) { "Open Advanced" }
    end
  end

  # Outside the stream target: a derivation (always an unsaved theme) must not erase it.
  def all_values_link
    return unless @group.values_path

    p(class: "pt-2 text-xs") do
      a(href: @group.values_path, class: "inline-block py-1 underline underline-offset-4", aria: { label: "See all values for #{@group.label}" }, data: { testid: "all-values-link" }) { "See all values" }
    end
  end
end
