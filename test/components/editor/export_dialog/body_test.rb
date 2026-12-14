require "test_helper"

class Components::Editor::ExportDialog::BodyTest < ActiveSupport::TestCase
  # The view's fold, written once: hidden while a download's block shows and its skip disclosure is closed.
  FOLDED_UNTIL_SKIP = "group-has-[[data-download-next]:not([hidden])_[data-skip-file]:not([open])]/downloads:hidden".freeze

  def render_body(theme)
    sharing = Exports::Presenter::Sharing.new(theme, base_url: "https://studio.test")
    Nokogiri::HTML.fragment(ApplicationController.render(Components::Editor::ExportDialog::Body.new(presenter: sharing), layout: false))
  end

  def variant_of(html, testid) = html.at_css("[data-testid=#{testid}]")["data-variant"]

  def yielded_to_outline?(node)
    classes = node["class"].split
    after_download_prefix = "group-has-[[data-download-next]:not([hidden])]/downloads:"

    Chadcn::Button::VARIANTS.fetch("outline").split.all? do |utility|
      dark_prefix = utility[/\Adark:/].to_s
      classes.include?("#{dark_prefix}#{after_download_prefix}#{utility.delete_prefix(dark_prefix)}")
    end
  end

  def start_testids(html) = html.css("[data-export-start]").map { |node| node["data-testid"] }

  test "a draft's dialog starts on the CSS download, and on nothing else" do
    assert_equal [ "download-css" ], start_testids(render_body(themes(:zinc)))
  end

  test "a published theme's dialog starts on the import command's Copy, never the file command's" do
    assert_equal [ "import-copy" ], start_testids(render_body(themes(:slate)))
  end

  test "the import command sits on its own row, Copy below it" do
    html = render_body(themes(:slate))
    command = html.at_css("[data-testid=import-command]")
    copy = html.at_css("[data-testid=import-copy]")

    assert_not_equal command.parent, copy.parent, "the command and Copy share a row"
    assert_no_match(/\bflex-1\b/, command["class"])
  end

  test "the command may wrap only between tokens, never inside a file name" do
    html = render_body(themes(:slate))
    command = html.at_css("[data-testid=import-command]")

    assert_no_match(/break-all/, command["class"])
    assert_equal %(bin/rails "theme:import[https://studio.test/t/slate.css]"), command.text
    assert_operator command.css("wbr").size, :>=, 3
    assert_no_match(%r{slate\.<wbr|sla<wbr|\.<wbr>css}, command.inner_html)
    assert_includes command.inner_html, %(slate.css]")
    assert_not_includes command.inner_html, "/<wbr>/"
  end

  test "the draft offer says the theme becomes public and can be undone" do
    text = render_body(themes(:zinc)).at_css("[data-testid=export-draft]").text

    assert_match(/This theme is not published yet/, text)
    assert_no_match(/draft/i, text)
    assert_match(/anyone with its link/, text)
    assert_match(/unpublish it at any time/, text)
  end

  test "the note beside Publish says its command imports from the public link" do
    text = render_body(themes(:zinc)).at_css("[data-testid=export-draft] p").text

    assert_match(/shows the command that imports it from that link/, text)
  end

  test "what to do with the downloaded file is written under the downloads and stays hidden until a download" do
    published = render_body(themes(:slate)).at_css("[data-testid=download-next]")
    draft = render_body(themes(:zinc)).at_css("[data-testid=download-next]")

    assert published.key?("hidden")
    assert_includes published.text, "In your app's folder"
    assert_includes published.text, "Replace path/to/theme.css"
    assert draft.key?("hidden")
    assert_includes draft.text, "Replace path/to/theme.css"
    assert_no_match(/import command below/, draft.text)
  end

  test "after a download one line says which path to replace and that ~ is not expanded" do
    assert_equal "Replace path/to/theme.css with the file's full path, without ~.", render_body(themes(:slate)).at_css("[data-testid=path-note]").text
  end

  test "only a published theme folds the public link away behind Or skip the file, inside the revealed block" do
    details = render_body(themes(:slate)).at_css("[data-testid=download-next] details[data-skip-file]")

    assert details, "no skip disclosure inside the revealed block"
    assert_equal "Or skip the file", details.at_css("summary").text.strip
    assert_not details.key?("open")
    assert_includes details.text, "import command below"
  end

  test "the skip disclosure's summary shows on keyboard focus what it shows on hover, with the theme's focus ring" do
    utilities = render_body(themes(:slate)).at_css("details[data-skip-file] summary")["class"].split
    hover_effects = utilities.filter_map { |utility| utility.delete_prefix("hover:") if utility.start_with?("hover:") }

    assert_not_empty hover_effects
    hover_effects.each { |effect| assert_includes utilities, "focus-visible:#{effect}", "hover:#{effect} has no keyboard twin" }
    assert_includes utilities, "focus-visible:ring-ring/50"
  end

  test "after a download the public link and its command fold away together until Or skip the file is opened" do
    wrapper = render_body(themes(:slate)).at_css("[data-testid=public-import]")

    assert wrapper.at_css("[data-testid=public-link]")
    assert wrapper.at_css("[data-testid=import-command]")
    assert_includes wrapper["class"].split, FOLDED_UNTIL_SKIP
    assert wrapper.ancestors.any? { |node| node["class"].to_s.split.include?("group/downloads") }, "the wrapper sits outside the downloads group"
    assert_not wrapper.ancestors.any? { |node| node["data-testid"] == "download-next" }
  end

  test "a draft has neither the skip disclosure nor the public wrapper" do
    html = render_body(themes(:zinc))

    assert_nil html.at_css("[data-testid=public-import]")
    assert_nil html.at_css("[data-skip-file]")
  end

  test "a published theme shows a Published badge and an Unpublish form for the dialog" do
    html = render_body(themes(:slate))
    form = html.at_css("[data-testid=export-unpublish-form]")

    assert_equal "Published", html.at_css("[data-testid=dialog-published]").text.strip
    assert_equal "Unpublish", html.at_css("[data-testid=export-unpublish]").text.strip
    assert_equal "delete", form.at_css("input[name=_method]")["value"]
    assert_equal "export_dialog", form.at_css("input[name=from]")["value"]
    assert_nil form.at_css("input[name=trigger]")
  end

  test "a row's published body sends its compact trigger with Unpublish" do
    sharing = Exports::Presenter::Sharing.new(themes(:slate), base_url: "https://studio.test")
    html = Nokogiri::HTML.fragment(ApplicationController.render(Components::Editor::ExportDialog::Body.new(presenter: sharing, compact: true), layout: false))
    form = html.at_css("[data-testid=export-unpublish-form]")

    assert_equal "delete", form.at_css("input[name=_method]")["value"]
    assert form.at_css("input[name=trigger][value=row]")
  end

  test "a draft theme offers to publish and shows no import command" do
    theme = themes(:zinc)
    html = render_body(theme)
    sharing = Exports::Presenter::Sharing.new(theme, base_url: "https://studio.test")

    assert_not sharing.published?
    assert html.at_css("[data-testid=export-draft]")
    assert html.at_css("[data-testid=export-publish]")
    assert_nil html.at_css("[data-testid=import-command]")
  end

  test "on a draft Publish is the filled button and both downloads are outline" do
    html = render_body(themes(:zinc))

    assert_equal "default", variant_of(html, "export-publish")
    assert_equal "outline", variant_of(html, "download-css")
    assert_equal "outline", variant_of(html, "download-json")
  end

  test "just after unpublishing Publish is the filled button too, and the dialog still starts on the CSS download" do
    html = render_stopped(themes(:zinc))

    assert_equal "default", variant_of(html, "export-publish")
    assert_equal "outline", variant_of(html, "download-css")
    assert_equal [ "download-css" ], start_testids(html)
  end

  test "a draft's Publish carries every utility of the outline variant, applied once the file's command shows" do
    assert yielded_to_outline?(render_body(themes(:zinc)).at_css("[data-testid=export-publish]"))
  end

  test "on a published theme the import command's Copy carries every utility of the outline variant too" do
    assert yielded_to_outline?(render_body(themes(:slate)).at_css("[data-testid=import-copy]"))
  end

  test "Publish and the file's command share the group that hands the fill over" do
    html = render_body(themes(:zinc))
    group = html.at_css("[data-testid=export-publish]").ancestors.find { |node| node["class"].to_s.split.include?("group/downloads") }

    assert group, "Publish sits outside the downloads group"
    assert group.at_css("[data-testid=download-next][data-download-next][hidden]"), "the hand-over selector keys on data-download-next, hidden until a download"
  end

  test "the CSS download never takes part in the fill hand-over" do
    [ :zinc, :slate ].each do |name|
      assert_no_match(/group-has-/, render_body(themes(name)).at_css("[data-testid=download-css]")["class"])
    end
  end

  test "on a published theme the import command's Copy and the file command's Copy are filled, and both downloads are outline" do
    html = render_body(themes(:slate))

    assert_equal "default", variant_of(html, "import-copy")
    assert_equal "outline", variant_of(html, "download-css")
    assert_equal "outline", variant_of(html, "download-json")
    assert_equal "default", variant_of(html, "file-command-copy")
  end

  test "on a draft the file command's Copy, hidden until a download, is filled for when it appears" do
    after = render_body(themes(:zinc)).at_css("[data-testid=download-next]")

    assert after.key?("hidden")
    assert_equal "default", variant_of(after, "file-command-copy")
  end

  test "a draft is downloadable right away through the studio's draft export, a published theme through its public URL" do
    draft = render_body(themes(:zinc))
    published = render_body(themes(:slate))

    assert_equal "/t/zinc.css?draft=1", draft.at_css("[data-testid=download-css]")["href"]
    assert_equal "/t/zinc.json?draft=1", draft.at_css("[data-testid=download-json]")["href"]
    assert_equal "theme.css", draft.at_css("[data-testid=download-css]")["download"]
    assert draft.at_css("[data-testid=download-css-status]")
    assert_equal "/t/slate.css", published.at_css("[data-testid=download-css]")["href"]
    assert_equal "/t/slate.json", published.at_css("[data-testid=download-json]")["href"]
  end

  test "a row's draft form tells the server its trigger was compact, the editor's does not" do
    sharing = Exports::Presenter::Sharing.new(themes(:zinc), base_url: "https://studio.test")
    row = Nokogiri::HTML.fragment(ApplicationController.render(Components::Editor::ExportDialog::Body.new(presenter: sharing, compact: true), layout: false))

    assert row.at_css("input[name=trigger][value=row]")
    assert_nil render_body(themes(:zinc)).at_css("input[name=trigger]")
  end

  test "after a download the file's command sits in its own code block with Copy, and one line says to replace the path" do
    [ :zinc, :slate ].each do |name|
      after = render_body(themes(name)).at_css("[data-testid=download-next]")
      command = after.at_css("code[data-testid=file-command]")

      assert_equal %(bin/rails "theme:import[path/to/theme.css]"), command.text
      assert_equal "source", command["data-editor--export-target"]
      assert_equal "Copy command", after.at_css("[data-testid=file-command-copy]").text.strip
      assert after.at_css("[data-testid=file-command-copy-status][role=status]")
      assert_includes after.text, "Replace path/to/theme.css"
    end
  end

  test "the file command copies within its own scope, never the published command" do
    html = render_body(themes(:slate))
    scope = html.at_css("[data-testid=file-command]").ancestors.find { |node| node["data-controller"] == "editor--export" }

    assert_equal "group", scope["role"]
    assert_equal "Import command for the downloaded file", scope["aria-label"]
    assert_equal "Copied", scope["data-editor--export-copied-label-value"]
    assert_nil scope.at_css("[data-testid=import-command]")
    assert_nil scope.at_css("[data-testid=download-css]")
  end

  test "a published theme shows its public link on its own, labelled and above the import command" do
    html = render_body(themes(:slate))
    link = html.at_css("[data-testid=public-link]")
    group = link.ancestors.find { |node| node["role"] == "group" }
    order = html.css("[data-testid=public-link], [data-testid=import-command]").map { |node| node["data-testid"] }

    assert_equal "https://studio.test/t/slate.css", link.text
    assert_equal "Public link", html.at_css("##{group["aria-labelledby"]}").text
    assert_equal [ "public-link", "import-command" ], order
  end

  test "the public link has its own outline Copy, named apart from the command's, and never takes the dialog's start" do
    html = render_body(themes(:slate))
    copy = html.at_css("[data-testid=public-link-copy]")

    assert_equal "Copy link", copy.text.strip
    assert_equal "outline", variant_of(html, "public-link-copy")
    assert_equal "default", variant_of(html, "import-copy")
    assert_not copy.key?("data-export-start")
    assert html.at_css("[data-testid=public-link-copy-status][role=status]")
  end

  test "the import command's Copy says what it copies, like the file command's, beside Copy link" do
    html = render_body(themes(:slate))

    assert_equal "Copy command", html.at_css("[data-testid=import-copy]").text.strip
    assert_equal "Copy command", html.at_css("[data-testid=file-command-copy]").text.strip
    assert_equal "Copy link", html.at_css("[data-testid=public-link-copy]").text.strip
  end

  test "the public link copies within its own scope, never a command" do
    html = render_body(themes(:slate))
    scope = html.at_css("[data-testid=public-link]").ancestors.find { |node| node["data-controller"] == "editor--export" }

    assert_equal "source", html.at_css("[data-testid=public-link]")["data-editor--export-target"]
    assert_equal "Copied", scope["data-editor--export-copied-label-value"]
    assert_nil scope.at_css("[data-testid=import-command]")
    assert_nil scope.at_css("[data-testid=file-command]")
  end

  test "each theme's labels carry its own id, since several dialogs live on one page" do
    theme = themes(:slate)
    ids = render_body(theme).css("[role=group][aria-labelledby]").map { |node| node["aria-labelledby"] }

    assert_equal 2, ids.uniq.size
    ids.each { |id| assert_includes id.split("-"), theme.id.to_s }
  end

  test "a draft theme shows no public link" do
    html = render_body(themes(:zinc))

    assert_nil html.at_css("[data-testid=public-link]")
    assert_nil html.at_css("[data-testid=public-link-copy]")
  end

  def render_stopped(theme)
    sharing = Exports::Presenter::Sharing.new(theme, base_url: "https://studio.test")
    Nokogiri::HTML.fragment(ApplicationController.render(Components::Editor::ExportDialog::Body.new(presenter: sharing, unpublished: true), layout: false))
  end

  test "just after unpublishing, a status line says sharing stopped in place of the first-time wording" do
    draft = render_stopped(themes(:zinc)).at_css("[data-testid=export-draft]")
    line = draft.at_css("[data-testid=export-stopped][role=status]")

    assert_equal "Zinc is no longer shared. Its public link has stopped working.", line.text
    assert_no_match(/not published yet/, draft.text)
    assert draft.at_css("[data-testid=export-publish]")
  end

  test "just after unpublishing, the CSS download the dialog starts on is described by that line" do
    html = render_stopped(themes(:zinc))
    line = html.at_css("[data-testid=export-stopped]")

    assert_predicate line["id"], :present?
    assert_equal line["id"], html.at_css("[data-testid=download-css]")["aria-describedby"]
  end

  test "a draft that was not just unpublished keeps the first-time wording and no status line" do
    html = render_body(themes(:zinc))

    assert_nil html.at_css("[data-testid=export-stopped]")
    assert_nil html.at_css("[data-testid=download-css]")["aria-describedby"]
  end
end
