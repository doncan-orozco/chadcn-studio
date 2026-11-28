require "test_helper"

class Themes::Presenter::CardTest < ActiveSupport::TestCase
  setup { @card = Themes::Presenter::Card.new(themes(:blue), base_url: "http://example.test") }

  test "swatches are the primary, secondary, accent and five chart colors, styled from validated oklch" do
    assert_equal Themes::Presenter::Card::SWATCHES, @card.swatches.map(&:name)
    assert_equal "background-color: oklch(0.488 0.243 264.376)", @card.swatches.first.style
  end

  test "a stored value that is not a color never reaches a style attribute and does not fail the list" do
    theme = themes(:blue)
    theme.light = theme.light.merge("primary" => "red; background: url(x)")
    card = Themes::Presenter::Card.new(theme, base_url: "http://example.test")

    refute_includes card.swatches.map(&:name), "primary"
    assert_empty(card.swatches.reject { |swatch| swatch.style.match?(/\Abackground-color: oklch\([\d. ]+\)\z/) })
  end

  test "swatches label names the theme" do
    assert_equal "Blue color swatches", @card.swatches_label
  end

  test "badge variant and edit label" do
    assert_equal "secondary", @card.badge_variant
    assert_equal "default", Themes::Presenter::Card.new(themes(:slate), base_url: "http://example.test").badge_variant
    assert_equal "Edit or rename Blue", @card.edit_label
    assert @card.edit_label.start_with?(@card.edit_text)
  end

  test "delete label names the theme and starts with the visible Delete" do
    assert_equal "Delete Blue", @card.delete_label
  end

  test "paths, status and date" do
    assert_equal "/themes/#{themes(:blue).id}/edit", @card.edit_path
    assert_equal "Not published", @card.status_label
    assert_equal "Published", Themes::Presenter::Card.new(themes(:slate), base_url: "http://example.test").status_label
    assert_match(/\ACreated \w+ \d+, \d{4}\z/, @card.created_label)
  end

  test "only a fresh card's title link opts out of prefetch" do
    assert_empty @card.edit_link_data
    assert_equal({ turbo_prefetch: "false" }, Themes::Presenter::Card.new(themes(:blue), base_url: "http://example.test", fresh_ids: [ themes(:blue).id ]).edit_link_data)
  end

  test "sharing is the editor's export presenter for this theme" do
    sharing = @card.sharing

    assert_equal "Export Blue", sharing.dialog_title
    assert_equal "http://example.test/t/blue.css", sharing.css.url
  end
end
