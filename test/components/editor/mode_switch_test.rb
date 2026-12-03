require "test_helper"

class Components::Editor::ModeSwitchTest < ActiveSupport::TestCase
  setup { @fragment = Nokogiri::HTML5.fragment(Components::Editor::ModeSwitch.new.call) }

  test "the switch is a 24 px target whose visible label Dark preview is its name" do
    label = @fragment.at_css("div.min-h-6 > label.min-h-6[for=preview-dark]")

    assert_equal "Dark preview", label.text
    assert_nil @fragment.at_css("[id=preview-dark]")["aria-label"], "an aria-label would override the visible label"
  end

  test "no Preview: caption competes with the label" do
    assert_nil @fragment.at_css("[data-testid=preview-mode-caption]")
    assert_equal "Dark preview On", @fragment.at_css("[data-testid=preview-mode]").text.squish
  end

  test "the On badge keeps its space until the switch is checked, so the toolbar does not shift" do
    badge = @fragment.at_css("[data-testid=dark-preview-badge]")
    classes = badge["class"].split

    assert_includes classes, "invisible"
    assert_includes classes, "group-has-[[aria-checked=true]]/mode:visible"
    assert_not_includes classes, "hidden"
    assert_equal "true", badge["aria-hidden"], "the switch already announces its state"
  end
end
