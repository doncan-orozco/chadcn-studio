require "test_helper"

class Components::Editor::ErrorListTest < ActiveSupport::TestCase
  test "every message is an item of a named list the keyboard can reach" do
    list = render_list([ "--foreground on --background", "Radius must be between 0 and 1.5rem" ]).at_css("ul")

    assert_equal "Errors", list["aria-label"]
    assert_equal "0", list["tabindex"]
    assert_equal [ "--foreground on --background", "Radius must be between 0 and 1.5rem" ], list.css("li").map(&:text)
  end

  test "renders nothing without messages, so no empty stop is left in the tab order" do
    assert_empty render_list([]).children
  end

  private

  def render_list(messages) = Nokogiri::HTML5.fragment(Components::Editor::ErrorList.new(messages: messages).call)
end
