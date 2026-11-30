require "test_helper"

class Components::Shared::SetupNoteTest < ActiveSupport::TestCase
  test "one muted status line carrying the text it is given" do
    line = Nokogiri::HTML5.fragment(ApplicationController.render(Components::Shared::SetupNote.new(text: "Not set up."), layout: false)).at_css("p")

    assert_equal "Not set up.", line.text.strip
    assert_nil line["role"]
    assert_includes line["class"].split, "text-foreground/70"
  end

  test "renders nothing without a text" do
    assert_empty ApplicationController.render(Components::Shared::SetupNote.new(text: nil), layout: false).strip
  end
end
