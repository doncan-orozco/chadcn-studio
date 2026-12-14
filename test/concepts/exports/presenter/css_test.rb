require "test_helper"

class Exports::Presenter::CssTest < ActiveSupport::TestCase
  BASE = "https://studio.test".freeze
  URL = "#{BASE}/t/slate.css".freeze

  test "holds the markers, a source line and the palette" do
    export = Exports::Presenter::Css.new(themes(:slate), base_url: BASE)
    lines = export.body.lines.map(&:chomp)

    assert_equal Chadcn::Theme::COLORS_START, lines.first
    assert_includes export.body, "/* source: chadcn-studio Slate #{URL} */"
    assert_includes lines, Chadcn::Theme::COLORS_END
    assert_equal themes(:slate).palette, Chadcn::Theme.parse(export.body)
  end

  test "a name cannot close the source comment" do
    theme = themes(:slate)
    theme.name = "x */ :root { --background: red; } /*"

    body = Exports::Presenter::Css.new(theme, base_url: BASE).body

    assert_equal 1, body.scan(%r{^/\* source:}).size
    assert_equal theme.palette, Chadcn::Theme.parse(body)
  end

  test "names the file, the content type and the import command" do
    export = Exports::Presenter::Css.new(themes(:slate), base_url: BASE)

    assert_equal "theme.css", export.filename
    assert_equal "Download theme.css", export.download_label
    assert_equal "Downloaded theme.css", export.downloaded_label
    assert_equal "text/css", export.content_type
    assert_equal %(bin/rails "theme:import[#{URL}]"), export.import_command
  end

  test "the file's command imports from the placeholder path, and its lead names no command" do
    draft = Exports::Presenter::Css.new(themes(:zinc), base_url: BASE)

    assert_equal %(bin/rails "theme:import[path/to/theme.css]"), draft.file_import_command
    assert_includes draft.run_lead, "In your app's folder"
    assert_not_includes draft.run_lead, "theme:import"
  end

  test "the path note is one short sentence that names the placeholder and says no tilde" do
    note = Exports::Presenter::Css.new(themes(:zinc), base_url: BASE).path_note

    assert_equal "Replace path/to/theme.css with the file's full path, without ~.", note
    assert_operator note.length, :<=, 70
    assert_equal 1, note.scan(/[.!?](?:\s|\z)/).size
  end

  test "only a published theme offers to skip the file, with one line saying how" do
    draft = Exports::Presenter::Css.new(themes(:zinc), base_url: BASE)
    published = Exports::Presenter::Css.new(themes(:slate), base_url: BASE)

    assert_nil draft.skip_label
    assert_nil draft.skip_note
    assert_equal "Or skip the file", published.skip_label
    assert_includes published.skip_note, "import command below"
    assert_includes published.skip_note, "public link"
    assert_not_includes published.skip_note, "\n"
  end

  test "it names the public link and its Copy apart from the import command's" do
    export = Exports::Presenter::Css.new(themes(:slate), base_url: BASE)

    assert_equal URL, export.url
    assert_equal "Public link", export.link_label
    assert_equal "Copy link", export.copy_link_label
  end

  test "its download path is the public URL once published and the draft export before" do
    published = Exports::Presenter::Css.new(themes(:slate), base_url: BASE)
    draft = Exports::Presenter::Css.new(themes(:zinc), base_url: BASE)

    assert_equal "/t/slate.css", published.download_path
    assert_equal "/t/zinc.css?draft=1", draft.download_path
  end
end
