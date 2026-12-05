require "test_helper"

class Components::Shared::SetupNoteTest < ActiveSupport::TestCase
  test "one muted status line carrying the text it is given" do
    line = Nokogiri::HTML5.fragment(ApplicationController.render(Components::Shared::SetupNote.new(text: "Not set up."), layout: false)).at_css("p")

    assert_equal "Not set up.", line.text.strip
    assert_nil line["role"]
    assert_includes line["class"].split, "text-foreground/70"
  end

  test "a muted line takes the tone of a hint instead of the stronger one" do
    classes = Nokogiri::HTML5.fragment(ApplicationController.render(Components::Shared::SetupNote.new(text: "Not set up.", muted: true), layout: false)).at_css("p")["class"].split

    assert_includes classes, "text-muted-foreground"
    assert_not_includes classes, "text-foreground/70"
  end

  test "renders nothing without a text" do
    assert_empty ApplicationController.render(Components::Shared::SetupNote.new(text: nil), layout: false).strip
  end
end
