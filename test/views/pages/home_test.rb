require "test_helper"

class Views::Pages::HomeTest < ActiveSupport::TestCase
  BASE = "https://studio.test".freeze

  test "a studio that cannot generate puts one muted line right under Create theme and no way to describe" do
    page = render_home(configured: false)

    assert_equal "Create theme from a color", page.at_css("a[href='/themes/new']").text.strip
    note = page.at_css("a[href='/themes/new']").parent.next_element

    assert_equal "setup-note", note["data-testid"]
    assert_includes note["class"].split, "text-foreground/70"
    assert_includes note.text, "not set up in this studio"
    assert_nil page.at_css("#generation-prompt, [data-testid=generate]")
    assert_empty page.css("a").select { |link| link.text.strip == "Describe a theme" }
  end

  test "a studio that can generate offers Describe a theme and says nothing about setup" do
    page = render_home(configured: true)

    assert_empty page.css("[data-testid=setup-note]")
    assert_equal 1, page.css("a").count { |link| link.text.strip == "Describe a theme" }
  end

  private

  def render_home(configured:)
    presenter = Themes::Presenter::List.new(Theme.none, configured: configured, base_url: BASE)
    Nokogiri::HTML5.fragment(ApplicationController.render(Views::Pages::Home.new(presenter), layout: false))
  end
end
