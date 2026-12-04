require "test_helper"

class Components::Themes::RowTest < ActiveSupport::TestCase
  test "the row is one link to the editor, carrying the theme's DOM id" do
    link = render_row(themes(:zinc)).at_css("a")

    assert_equal "theme-row-#{themes(:zinc).id}", link["id"]
    assert_equal Components::Themes::Row.dom_id(themes(:zinc).id), link["id"]
    assert_equal edit_path(themes(:zinc)), link["href"]
    assert_equal "Zinc", link.at_css("[data-link-name]").text
    assert_includes link.text, "Edit or rename"
  end

  test "a published theme's row says Published, a draft's says nothing" do
    assert_equal "Published", render_row(themes(:slate)).at_css("[data-testid=row-published]").text
    assert_nil render_row(themes(:zinc)).at_css("[data-testid=row-published]")
  end

  test "the swatch is decoration in the theme's primary" do
    swatch = render_row(themes(:zinc)).at_css("a [aria-hidden=true][style]")

    assert_match(/\Abackground-color: oklch\(/, swatch["style"])
  end

  test "only a fresh theme's row opts out of prefetch" do
    assert_equal "false", render_row(themes(:zinc), fresh_ids: [ themes(:zinc).id ]).at_css("a")["data-turbo-prefetch"]
    assert_nil render_row(themes(:zinc)).at_css("a")["data-turbo-prefetch"]
  end

  test "extra attributes reach the link without taking over its id or href" do
    link = render_row(themes(:zinc), class: "extra", data: { testid: "home-row" }, id: "other", href: "/elsewhere").at_css("a")

    assert_includes link["class"].split, "extra"
    assert_includes link["class"].split, "flex"
    assert_equal "home-row", link["data-testid"]
    assert_equal Components::Themes::Row.dom_id(themes(:zinc).id), link["id"]
    assert_equal edit_path(themes(:zinc)), link["href"]
  end

  private

  def edit_path(theme) = Rails.application.routes.url_helpers.edit_theme_path(theme)

  def render_row(theme, fresh_ids: [], **attrs)
    card = Themes::Presenter::Card.new(theme, base_url: "https://studio.test", fresh_ids: fresh_ids)
    Nokogiri::HTML5.fragment(ApplicationController.render(Components::Themes::Row.new(card: card, **attrs), layout: false))
  end
end
