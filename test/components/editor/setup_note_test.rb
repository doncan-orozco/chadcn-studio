require "test_helper"

class Components::Editor::SetupNoteTest < ActiveSupport::TestCase
  test "one muted status line carrying the text it is given" do
    line = Nokogiri::HTML5.fragment(ApplicationController.render(Components::Editor::SetupNote.new(text: "Not set up."), layout: false)).at_css("p")

    assert_equal "Not set up.", line.text.strip
    assert_equal "status", line["role"]
    assert_includes line["class"].split, "text-muted-foreground"
    assert_equal "generation_status", line["id"]
  end

  test "renders nothing without a text" do
    assert_empty ApplicationController.render(Components::Editor::SetupNote.new(text: nil), layout: false).strip
  end
end
