require "test_helper"

class Components::Themes::UndoButtonTest < ActiveSupport::TestCase
  test "renders a POST form with a CSRF token, the signed token and an Undo submit" do
    page = render_button(action: "/restorations", token: "signed")

    assert page.at_css("form[action='/restorations'][method=post]")
    assert page.at_css("form input[name=authenticity_token]")
    assert_equal "signed", page.at_css("form input[name=token][type=hidden]")["value"]
    assert_equal "Undo", page.at_css("button[type=submit][data-testid=undo-delete]").text
  end

  test "the label is a kwarg" do
    assert_equal "Bring back", render_button(action: "/restorations", token: "t", label: "Bring back").at_css("button").text
  end

  private

  def render_button(**options)
    Nokogiri::HTML5.fragment(ApplicationController.render(Components::Themes::UndoButton.new(**options), layout: false))
  end
end
