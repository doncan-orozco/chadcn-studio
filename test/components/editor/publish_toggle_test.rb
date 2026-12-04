require "test_helper"

class Components::Editor::PublishToggleTest < ActiveSupport::TestCase
  test "an unpublished theme's Publish says what publishing does and that Export is the way into your app" do
    button = render_toggle(themes(:blue)).at_css("[data-testid=publish-toggle]")

    assert_equal "Publish", button.text.strip
    assert_equal "Publishing makes the theme readable by anyone with its link. To use it in your app, use Export to your app.", button["title"]
  end

  test "a published theme's Unpublish carries no publishing hint" do
    button = render_toggle(themes(:slate)).at_css("[data-testid=publish-toggle]")

    assert_equal "Unpublish", button.text.strip
    assert_nil button["title"]
  end

  private

  def render_toggle(theme)
    sharing = Exports::Presenter::Sharing.new(theme, base_url: "https://studio.test")
    Nokogiri::HTML5.fragment(ApplicationController.render(Components::Editor::PublishToggle.new(presenter: sharing), layout: false))
  end
end
