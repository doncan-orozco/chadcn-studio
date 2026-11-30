require "test_helper"

class Views::Themes::IndexTest < ActiveSupport::TestCase
  test "a deleted status names the theme and offers Undo that posts the token to restore" do
    page = render_index(deleted: "Zinc deleted", undo_token: "signed-token")

    assert page.has_css?("[role=status][data-testid=deleted-status]", text: "Zinc deleted")
    form = page.find("form[action='#{Rails.application.routes.url_helpers.restorations_path}']")

    assert_equal "signed-token", form.find_field("token", type: :hidden).value
    assert_equal "Undo", form.find("button[data-testid=undo-delete]").text
  end

  test "no undo token, no Undo button" do
    assert_not render_index(deleted: "Zinc deleted").has_css?("[data-testid=undo-delete]")
  end

  test "no deleted status by default" do
    assert_not render_index.has_css?("[data-testid=deleted-status]")
  end

  private

  def render_index(**options)
    presenter = Themes::Presenter::List.new(Theme.all, base_url: "http://example.test", **options)
    Capybara.string(ApplicationController.render(Views::Themes::Index.new(presenter), layout: false))
  end
end
