require "test_helper"

class Components::Editor::ExportDialogTest < ActiveSupport::TestCase
  def render_dialog(theme, **options)
    sharing = Exports::Presenter::Sharing.new(theme, base_url: "https://studio.test")
    Nokogiri::HTML5.fragment(ApplicationController.render(Components::Editor::ExportDialog.new(presenter: sharing, **options), layout: false))
  end

  def description(template) = template.at_css("[data-slot=dialog-description]").text.strip

  def dialog_id(html) = html.at_css("[data-chadcn--dialog-id-value]")["data-chadcn--dialog-id-value"]

  test "the host and the dialog are named after the theme, so several can share a page" do
    blue = render_dialog(themes(:blue))
    slate = render_dialog(themes(:slate))

    assert blue.at_css("##{Components::Editor::ExportDialog.host_id(themes(:blue).id)}")
    assert slate.at_css("##{Components::Editor::ExportDialog.host_id(themes(:slate).id)}")
    assert_not_equal dialog_id(blue), dialog_id(slate)
  end

  test "the host hands the dialog's opening focus to editor--export, naming its own dialog" do
    [ :blue, :slate ].each do |name|
      html = render_dialog(themes(name))
      host = html.at_css("##{Components::Editor::ExportDialog.host_id(themes(name).id)}")

      assert_equal "editor--export", host["data-controller"]
      assert_equal "chadcn--dialog:open-auto-focus->editor--export#focusStart", host["data-action"]
      assert_equal dialog_id(html), host["data-editor--export-dialog-id-param"]
    end
  end

  DRAFT_INTRO = "Publish to get the command that imports it into your app, or download theme.css to import the file."
  PUBLISHED_INTRO = "Copy the command that imports it into your app, or download theme.css to import the file."

  test "a draft's description leads with Publish for the import command and offers the file as the other route" do
    template = render_dialog(themes(:blue)).at_css("template")

    assert_equal DRAFT_INTRO, description(template)
    assert_operator description(template).index("Publish"), :<, description(template).index("download")
    assert template.at_css("[data-testid=export-draft]")
  end

  test "each description is one sentence and leaves the publishing details to the note beside Publish" do
    [ :blue, :slate ].each do |name|
      text = description(render_dialog(themes(name)).at_css("template"))

      assert_equal 1, text.scan(/\.(?:\s|\z)/).size
      assert_no_match(/once published|anyone|unpublish|link/i, text)
    end
  end

  test "a published theme's description names Copy, since its dialog has no offer to publish again" do
    template = render_dialog(themes(:slate), open: true).at_css("template")

    assert_equal PUBLISHED_INTRO, description(template)
    assert template.at_css("[data-testid=dialog-published]")
    assert_nil template.at_css("[data-testid=export-draft]")
    assert_nil template.at_css("[data-testid=export-publish]")
  end

  test "a dialog reopened after unpublishing goes back to the draft's description" do
    template = render_dialog(themes(:blue), open: true, unpublished: true).at_css("template")

    assert_equal DRAFT_INTRO, description(template)
  end

  test "the editor's trigger reads as the way into your app, with no label of its own" do
    trigger = render_dialog(themes(:blue)).at_css("[data-testid=export]")

    assert_equal "Export to your app", trigger.text.strip
    assert_nil trigger["aria-label"]
  end

  test "the editor's trigger is the default look that goes outline once the editor is dirty; a row's stays outline" do
    editor = render_dialog(themes(:blue)).at_css("[data-testid=export]")
    row = render_dialog(themes(:blue), compact: true).at_css("[data-testid=export]")

    assert_equal "export", editor["data-editor--preview-target"]
    assert_includes editor["class"], "data-[dirty]:bg-background"
    assert_includes editor["class"], "bg-primary"
    assert_nil row["data-editor--preview-target"]
    assert_not_includes row["class"], "bg-primary"
  end

  test "a row's trigger is small and named after its theme, starting with the visible text" do
    trigger = render_dialog(themes(:blue), compact: true).at_css("[data-testid=export]")

    assert_equal "Export", trigger.text.strip
    assert_equal "Export Blue", trigger["aria-label"]
  end

  test "a dialog reopened after unpublishing tells its body that sharing stopped" do
    template = render_dialog(themes(:blue), open: true, unpublished: true).at_css("template")

    assert template.at_css("[data-testid=export-stopped]")
  end
end
