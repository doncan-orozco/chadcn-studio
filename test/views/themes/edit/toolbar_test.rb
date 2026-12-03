require "test_helper"

class Views::Themes::Edit::ToolbarTest < ActiveSupport::TestCase
  test "the status reads only Saved on an ordinary visit" do
    status = render_status

    assert_equal "Saved", status.at_css("[data-testid=saved]").text
    assert_nil status.at_css("[data-testid=saved-detail]")
  end

  test "after a save the status says what was kept in a detail the preview controller can remove" do
    status = render_status(saved_summary: "corner radius changed")

    assert_equal "Saved: corner radius changed", status.at_css("[data-testid=saved]").text
    assert_equal "savedDetail", status.at_css("[data-testid=saved-detail]")["data-editor--preview-target"]
  end

  test "the saved summary is text, never markup" do
    status = render_status(saved_summary: "renamed from <b>x</b>")

    assert_equal ": renamed from <b>x</b>", status.at_css("[data-testid=saved-detail]").text
    assert_nil status.at_css("b")
  end

  private

  def render_status(**options)
    view = Views::Themes::Edit::Toolbar.new(Themes::Presenter::Editor.new(themes(:zinc), **options))
    Nokogiri::HTML5.fragment(ApplicationController.render(view, layout: false)).at_css("[role=status]")
  end
end
