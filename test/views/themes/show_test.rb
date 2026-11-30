require "test_helper"

class Views::Themes::ShowTest < ActionDispatch::IntegrationTest
  test "Preview and edit opts out of prefetch for a fresh theme" do
    render_show(fresh: true)

    assert_select "a[href=?][data-turbo-prefetch=false]", edit_theme_path(themes(:zinc)), text: "Preview and edit"
  end

  test "Preview and edit keeps the default prefetch otherwise" do
    render_show(fresh: false)

    assert_select "a[href=?]", edit_theme_path(themes(:zinc)), text: "Preview and edit"
    assert_select "a[data-turbo-prefetch]", count: 0
  end

  private

  def render_show(fresh:)
    presenter = Themes::Presenter::Show.new(themes(:zinc), fresh:)
    @selected = Nokogiri::HTML5.fragment(ApplicationController.render(Views::Themes::Show.new(presenter), layout: false))
  end

  def document_root_element = @selected
end
