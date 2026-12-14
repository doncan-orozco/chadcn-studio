# frozen_string_literal: true

# The body of the Export dialog: the downloads always (a draft's go through the studio's own `?draft=1` export), then the publish
# offer on a draft, whose Publish is the filled button until a download shows the file's command. Once public it opens with the
# Published state and Unpublish, and the downloads are followed by the public link and its import command, each with its own
# Copy. A download shows the file's command with the filled Copy and folds the public link and its command behind "Or skip the
# file" until asked, so one command sits beside the downloaded file. Right after Unpublish, the offer says that sharing stopped.
class Components::Editor::ExportDialog::Body < Components::Base
  include Phlex::Rails::Helpers::FormAuthenticityToken

  ORIGIN = "export_dialog"
  # The publish form says which trigger its dialog came from (`trigger=row`), so the response rebuilds that very trigger.
  TRIGGER_ROW = "row"
  # Once a download shows the file's command, that Copy takes the fill and a draft's Publish or a published theme's import Copy
  # gives it up: a copy of `Chadcn::Button::VARIANTS["outline"]` behind the downloads group (Tailwind needs the literal classes).
  YIELDED = "group-has-[[data-download-next]:not([hidden])]/downloads:border " \
            "group-has-[[data-download-next]:not([hidden])]/downloads:bg-background " \
            "group-has-[[data-download-next]:not([hidden])]/downloads:text-foreground " \
            "group-has-[[data-download-next]:not([hidden])]/downloads:shadow-xs " \
            "group-has-[[data-download-next]:not([hidden])]/downloads:hover:bg-accent " \
            "group-has-[[data-download-next]:not([hidden])]/downloads:hover:text-accent-foreground " \
            "dark:group-has-[[data-download-next]:not([hidden])]/downloads:border-input " \
            "dark:group-has-[[data-download-next]:not([hidden])]/downloads:bg-input/30 " \
            "dark:group-has-[[data-download-next]:not([hidden])]/downloads:hover:bg-input/50"
  private_constant :YIELDED
  # The public link and the import command are hidden once a download shows the revealed block and its "Or skip the file"
  # disclosure is still closed (`_` is the descendant space; the details sits inside `[data-download-next]`).
  FOLDED_AFTER_DOWNLOAD = "group-has-[[data-download-next]:not([hidden])_[data-skip-file]:not([open])]/downloads:hidden"
  private_constant :FOLDED_AFTER_DOWNLOAD
  # A text disclosure, not a button: pointer, underline on hover and keyboard focus alike, and the theme's focus ring.
  SKIP_SUMMARY = "w-fit cursor-pointer rounded-sm underline-offset-4 hover:text-foreground hover:underline " \
                 "focus-visible:text-foreground focus-visible:underline focus-visible:outline-none " \
                 "focus-visible:ring-[3px] focus-visible:ring-ring/50"
  private_constant :SKIP_SUMMARY
  # An `editor--export` scope of its own, so a Copy inside it reads and confirms only what sits beside it.
  COPY_SCOPE = { controller: "editor--export", editor__export_copied_label_value: "Copied" }.freeze
  private_constant :COPY_SCOPE

  # unpublished: sharing has just stopped, so a draft's offer says so instead of introducing Publish.
  def initialize(presenter:, compact: false, unpublished: false)
    @presenter = presenter
    @compact = compact
    @unpublished = unpublished
  end

  def view_template
    div(class: "group/downloads grid gap-4", data: { controller: "editor--export", editor__export_downloaded_label_value: @presenter.css.downloaded_label, editor__export_copied_label_value: "Copied" }) do
      published_row if @presenter.published?
      downloads
      @presenter.published? ? public_import : draft_offer
    end
  end

  private

  # An unpublished theme is downloaded right away; only the public URL and the import command wait for Publish.
  def draft_offer
    publication_form(class: "grid gap-3", data: { testid: "export-draft" }) do
      @unpublished ? stopped_line : first_time_line
      render Chadcn::Button.new(type: "submit", variant: "default", class: YIELDED, data: { testid: "export-publish" }) { "Publish and show import command" }
    end
  end

  def first_time_line
    p(class: "text-sm text-muted-foreground") { "This theme is not published yet. Publishing makes it readable by anyone with its link and shows the command that imports it from that link; you can unpublish it at any time." }
  end

  def stopped_line
    p(id: stopped_line_id, role: "status", class: "text-sm text-muted-foreground", data: { testid: "export-stopped" }) { "#{@presenter.name} is no longer shared. Its public link has stopped working." }
  end

  # Several themes' dialogs live on one page.
  def stopped_line_id = "export-stopped-#{@presenter.id}"

  def downloads
    div(class: "grid gap-2") do
      div(class: "flex gap-2") { download_buttons }
      span(class: "text-sm text-muted-foreground", role: "status", data: { testid: "download-css-status", editor__export_target: "downloadStatus" })
      next_steps
    end
  end

  # Hidden until a download starts (the controller shows it), and gone again when the dialog closes: the command for the downloaded
  # file, which path to replace in it, and on a published theme the "Or skip the file" disclosure that brings the public link back.
  def next_steps
    div(class: "grid gap-1 text-sm text-muted-foreground", hidden: true, data: { download_next: true, testid: "download-next", editor__export_target: "afterDownload" }) do
      p { @presenter.css.run_lead }
      file_command
      p(data: { testid: "path-note" }) { @presenter.css.path_note }
      skip_file if @presenter.published?
    end
  end

  # Closed until asked; opening it shows the public link and its command again (see FOLDED_AFTER_DOWNLOAD).
  def skip_file
    details(class: "grid gap-1", data: { skip_file: true }) do
      summary(class: SKIP_SUMMARY) { @presenter.css.skip_label }
      p { @presenter.css.skip_note }
    end
  end

  # Its own controller scope, so its Copy reads and confirms this command and never the published one.
  def file_command
    div(class: "grid gap-1 text-foreground", role: "group", aria: { label: "Import command for the downloaded file" }, data: COPY_SCOPE) do
      copy_block(@presenter.css.file_import_command, testid: "file-command", copy_testid: "file-command-copy", copy_label: "Copy command",
        copy_variant: "default")
    end
  end

  # The state and the way back, beside the public URL: Unpublish answers with the dialog open on its draft body.
  def published_row
    div(class: "flex items-center justify-between gap-2") do
      render Chadcn::Badge.new(data: { testid: "dialog-published" }) { "Published" }
      publication_form(unpublish: true, data: { testid: "export-unpublish-form" }) do
        render Chadcn::Button.new(type: "submit", variant: "outline", data: { testid: "export-unpublish" }) { "Unpublish" }
      end
    end
  end

  # The form to the publication (POST to publish, DELETE to unpublish) that says it comes from this dialog, and from which trigger.
  def publication_form(unpublish: false, **, &)
    form(action: @presenter.publication_path, method: "post", **) do
      input(type: "hidden", name: "_method", value: "delete") if unpublish
      input(type: "hidden", name: "authenticity_token", value: form_authenticity_token)
      input(type: "hidden", name: "from", value: ORIGIN)
      input(type: "hidden", name: "trigger", value: TRIGGER_ROW) if @compact
      yield
    end
  end

  def download_buttons
    # The CSS download is always outline: a draft's filled button is Publish and a published theme's the import command's Copy, until
    # a download shows the file's command, whose Copy takes the fill. A draft's dialog still opens with focus on this download
    # (`data-export-start`), so a stray Enter never publishes.
    render Chadcn::Button.new(as_child: :a, href: @presenter.css.download_path, download: @presenter.css.filename, variant: "outline", aria: { describedby: (stopped_line_id if @unpublished && !@presenter.published?) }, data: { testid: "download-css", action: "editor--export#downloaded", export_start: (true unless @presenter.published?) }) { @presenter.css.download_label }
    render Chadcn::Button.new(as_child: :a, href: @presenter.json.download_path, download: @presenter.json.filename, variant: "outline", data: { testid: "download-json" }) { "Download JSON" }
  end

  # What only a published theme has: the link to share, then the command that imports from it. One element, so a download can
  # fold both away until "Or skip the file" is opened.
  def public_import
    div(class: "grid gap-4 #{FOLDED_AFTER_DOWNLOAD}", data: { testid: "public-import" }) do
      public_link
      import_command
    end
  end

  # Its own controller scope, so the command's Copy stays the outer one: the dialog's start, and filled until a download shows the
  # file's command.
  def public_link
    labelled_group(@presenter.css.link_label, name: "public-link", data: COPY_SCOPE) do
      copy_block(@presenter.css.url, testid: "public-link", copy_testid: "public-link-copy", copy_label: @presenter.css.copy_link_label, copy_variant: "outline")
    end
  end

  def import_command
    labelled_group("Import into a chadcn app", name: "import-command") do
      copy_block(@presenter.css.import_command, testid: "import-command", copy_testid: "import-copy", copy_label: "Copy command", copy_variant: "default", copy_class: YIELDED, starts_dialog: true)
    end
  end

  # A group named by its visible label; the label's id carries the theme's, since several dialogs live on one page.
  def labelled_group(label, name:, data: {})
    label_id = "#{name}-label-#{@presenter.id}"
    div(class: "grid gap-1", role: "group", aria: { labelledby: label_id }, data:) do
      p(id: label_id, class: "text-sm font-medium leading-none") { label }
      yield
    end
  end

  # A text to copy (a terminal command or a URL), its Copy button below, and the line that announces the copy; the caller provides
  # the `editor--export` scope.
  def copy_block(text, testid:, copy_testid:, copy_label:, copy_variant:, copy_class: nil, starts_dialog: false)
    code(class: "block w-full break-words rounded-md border bg-muted px-3 py-2 font-mono text-xs", data: { testid:, editor__export_target: "source" }) { with_wrap_points(text) }
    div(class: "flex justify-end") do
      render Chadcn::Button.new(type: "button", variant: copy_variant, class: copy_class, data: { testid: copy_testid, editor__export_target: "button", action: "editor--export#copy", export_start: (true if starts_dialog) }) { copy_label }
    end
    span(class: "sr-only", role: "status", data: { testid: "#{copy_testid}-status", editor__export_target: "status" })
  end

  # Emits the text with a wrap opportunity after "/" and ":" (not between the slashes of "://") and before "[".
  def with_wrap_points(text)
    text.split(%r{(?<=[/:])(?!/)|(?=\[)}).each do |token|
      plain token
      wbr
    end
  end
end
