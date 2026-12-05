require "test_helper"

class Themes::Presenter::ListTest < ActiveSupport::TestCase
  BASE = "http://example.test"

  test "names the page All themes in its heading and the browser title, apart from home's Your themes" do
    list = Themes::Presenter::List.new([], base_url: BASE)

    assert_equal "All themes", list.title
    assert_equal "All themes - Chadcn Studio", list.document_title
  end

  test "wraps each theme in a card and counts them" do
    list = Themes::Presenter::List.new(Theme.order(:slug), base_url: BASE)

    assert_equal 3, list.cards.size
    assert_instance_of Themes::Presenter::Card, list.cards.first
    assert_equal "3 themes, newest first.", list.summary
    refute_predicate list, :empty?
  end

  test "a card is new only for the theme ids it is told about" do
    zinc = themes(:zinc)
    list = Themes::Presenter::List.new(Theme.order(:slug), base_url: BASE, fresh_ids: [ zinc.id ])

    assert_equal [ zinc.name ], list.cards.select(&:fresh?).map(&:name)
    assert_empty Themes::Presenter::List.new(Theme.all, base_url: BASE).cards.select(&:fresh?)
  end

  test "an empty list says so" do
    list = Themes::Presenter::List.new(Theme.none, base_url: BASE)

    assert_predicate list, :empty?
    assert_equal "No themes yet.", list.summary
  end

  test "New theme is the primary whether or not themes exist" do
    assert_equal "default", Themes::Presenter::List.new(Theme.all, base_url: BASE).new_theme_variant
    assert_equal "default", Themes::Presenter::List.new(Theme.none, base_url: BASE).new_theme_variant
  end

  test "the intro mentions describing only when generation is configured" do
    assert_includes Themes::Presenter::List.new(Theme.all, configured: true, base_url: BASE).intro, "describe a theme"
    assert_equal "Pick a color and get a whole shadcn theme.", Themes::Presenter::List.new(Theme.all, configured: false, base_url: BASE).intro
  end

  test "describing a theme is offered only when generation is configured" do
    assert_predicate Themes::Presenter::List.new(Theme.all, configured: true, base_url: BASE), :describable?
    refute_predicate Themes::Presenter::List.new(Theme.all, configured: false, base_url: BASE), :describable?
  end

  test "a studio that cannot generate says so as one note; one that can says nothing" do
    assert_nil Themes::Presenter::List.new(Theme.all, configured: true, base_url: BASE).setup_note
    assert_equal "Describing a theme is not set up in this studio.", Themes::Presenter::List.new(Theme.all, configured: false, base_url: BASE).setup_note
  end

  test "one theme is singular" do
    assert_equal "1 theme, newest first.", Themes::Presenter::List.new(Theme.where(slug: "zinc"), base_url: BASE).summary
  end

  test "a delete line and its token offer Undo; a line alone does not; neither says nothing" do
    both = Themes::Presenter::List.new(Theme.none, base_url: BASE, deleted: "Zinc deleted", undo_token: "t")

    assert_predicate both, :deleted?
    assert_predicate both, :undo?
    assert_equal "Zinc deleted", both.deleted
    refute_predicate Themes::Presenter::List.new(Theme.none, base_url: BASE, deleted: "Zinc deleted"), :undo?
    refute_predicate Themes::Presenter::List.new(Theme.none, base_url: BASE), :deleted?
  end
end
