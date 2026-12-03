require "test_helper"

class Components::Shell::FrameTest < ActiveSupport::TestCase
  test "the header nav names the theme list All themes, beside Components" do
    nav = render_frame.at_css("header nav[aria-label=Main]")
    routes = Rails.application.routes.url_helpers

    assert_equal [ [ "All themes", routes.themes_path ], [ "Components", routes.gallery_path ] ], nav.css("a").map { |link| [ link.text.strip, link["href"] ] }
  end

  test "a sidebar that is not html_safe is refused" do
    assert_raises(ArgumentError) { Components::Shell::Frame.new(sidebar: "<b>x</b>") }
  end

  private

  def render_frame = Nokogiri::HTML5.fragment(ApplicationController.render(Components::Shell::Frame.new, layout: false))
end
