require "test_helper"

class Components::Editor::PublishToggleTest < ActiveSupport::TestCase
  test "an unpublished theme offers Publish, with no hover-only hint that would compete with Export" do
    toggle = render_toggle(themes(:blue))
    button = toggle.at_css("[data-testid=publish-toggle]")

    assert_equal "Publish", button.text.strip
    assert_nil button["title"]
    assert_nil toggle.at_css("input[name=_method]")
  end

  test "a published theme offers Unpublish, which deletes the publication" do
    toggle = render_toggle(themes(:slate))

    assert_equal "Unpublish", toggle.at_css("[data-testid=publish-toggle]").text.strip
    assert_equal "delete", toggle.at_css("input[name=_method]")["value"]
  end

  private

  def render_toggle(theme)
    sharing = Exports::Presenter::Sharing.new(theme, base_url: "https://studio.test")
    Nokogiri::HTML5.fragment(ApplicationController.render(Components::Editor::PublishToggle.new(presenter: sharing), layout: false))
  end
end
