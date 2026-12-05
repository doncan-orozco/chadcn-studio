require "test_helper"

class Views::Themes::NewTest < ActiveSupport::TestCase
  test "a studio that cannot generate says so under the h1, above the color card, and renders no describe card" do
    page = render_new(configured: false)
    note = page.at_css("h1").next_element

    assert_equal "setup-note", note["data-testid"]
    assert_includes note.text, "not set up in this studio"
    assert_includes note.text, "Set ANTHROPIC_API_KEY and restart the studio"
    assert_equal "Name and brand color", page.at_css("[data-slot=card-title]").text.strip
    assert_nil page.at_css("#describe, #generation-prompt, [data-testid=generate]")
  end

  test "a studio that can generate keeps the describe card after the color card and no setup line" do
    page = render_new(configured: true)

    assert_empty page.css("[data-testid=setup-note]")
    assert page.at_css("#describe #generation-prompt")
    assert_equal "Or describe it", page.css("[data-slot=card-title]").last.text.strip
  end

  private

  def render_new(configured:)
    intake = Generations::Presenter::Intake.for(configured: configured)
    Nokogiri::HTML5.fragment(ApplicationController.render(Views::Themes::New.new(Theme.new, intake: intake), layout: false))
  end
end
