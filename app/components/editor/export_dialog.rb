# frozen_string_literal: true

# Getting the theme out: download the CSS or JSON and read the command that imports the public URL. A draft has no URL
# yet, so the dialog offers to publish it in place. The gem mounts the portal from an inert template on every open, so
# the publication answers with a Turbo Stream that replaces this whole host with the dialog open on the published body.
# The host also tells `editor--export` where the dialog starts: the gem skips links, so on a draft it would focus Publish.
class Components::Editor::ExportDialog < Components::Base
  # While the theme is saved, the editor's Export is the page's one primary (the default Button look). At the first edit the preview
  # controller sets `data-dirty` on it and Save takes the primary: this is a copy of `Chadcn::Button::VARIANTS["outline"]` behind
  # `data-[dirty]:`, dark mode included (Tailwind needs the literal classes).
  DIRTY = "data-[dirty]:border data-[dirty]:bg-background data-[dirty]:text-foreground data-[dirty]:shadow-xs " \
          "data-[dirty]:hover:bg-accent data-[dirty]:hover:text-accent-foreground " \
          "dark:data-[dirty]:border-input dark:data-[dirty]:bg-input/30 dark:data-[dirty]:hover:bg-input/50"
  private_constant :DIRTY

  # One host and one dialog per theme, so a list of themes can carry an Export dialog on every row.
  def self.host_id(theme_id) = "export-dialog-host-#{theme_id}"

  # compact: the small outline trigger of a theme row, named after the theme it exports ("Export Sunset").
  # unpublished: the dialog comes back right after Unpublish, and its body says that sharing stopped.
  def initialize(presenter:, open: false, compact: false, unpublished: false)
    @presenter = presenter
    @open = open
    @compact = compact
    @unpublished = unpublished
  end

  def view_template
    div(id: self.class.host_id(@presenter.id), class: "contents", data: focus_data) { dialog }
  end

  private

  # The gem dispatches the event on its own element, inside this host; the param names the dialog whose content to look into.
  def focus_data
    { controller: "editor--export", action: "chadcn--dialog:open-auto-focus->editor--export#focusStart", editor__export_dialog_id_param: dialog_id }
  end

  def dialog_id = "export-dialog-#{@presenter.id}"

  def dialog
    render Chadcn::Dialog.new(id: dialog_id, default_open: @open) do
      render Chadcn::Dialog::Trigger.new(as_child: trigger) { trigger_text }
      render Chadcn::Dialog::Portal.new do
        render Chadcn::Dialog::Content.new(close_class: Components::Editor::HitArea::CLOSE, data: { testid: "export-panel" }) do
          heading
          render Body.new(presenter: @presenter, compact: @compact, unpublished: @unpublished)
        end
      end
    end
  end

  # The editor's trigger carries the default look (see DIRTY); a row's stays outline. The accessible name starts with the visible text (WCAG 2.5.3): a row's "Export" is named after its theme; the editor's lone trigger says where the theme goes and needs no label.
  def trigger
    return Chadcn::Button.new(class: DIRTY, data: { testid: "export", editor__preview_target: "export" }) unless @compact

    Chadcn::Button.new(variant: "outline", size: "sm", aria: { label: @presenter.dialog_title }, data: { testid: "export" })
  end

  def trigger_text = @compact ? "Export" : "Export to your app"

  def heading
    render Chadcn::Dialog::Header.new do
      render(Chadcn::Dialog::Title.new { @presenter.dialog_title })
      render(Chadcn::Dialog::Description.new { description })
    end
  end

  # Each route is named with its goal; a published theme has no Publish left to name.
  def description
    if @presenter.published?
      "Copy the command below to import it into your app, or share it by its public link."
    else
      "Download theme.css to get the command that imports it into your app; publish to share it by link."
    end
  end
end
