require "test_helper"

class Themes::Service::UndoTokenTest < ActiveSupport::TestCase
  test "the snapshot holds the name, slug, inputs and published time" do
    theme = themes(:zinc)

    assert_equal %w[name slug inputs published_at], Themes::Service::UndoToken.snapshot(theme).keys
    assert_equal [ theme.name, theme.slug, theme.inputs ], Themes::Service::UndoToken.snapshot(theme).values_at("name", "slug", "inputs")
  end

  test "the store key is namespaced" do
    assert_equal "themes/undo/abc", Themes::Service::UndoToken.store_key("abc")
  end

  test "reads back the key it was issued for" do
    assert_equal "abc", Themes::Service::UndoToken.read(Themes::Service::UndoToken.issue("abc"))
  end

  test "a forged token reads as nil" do
    assert_nil Themes::Service::UndoToken.read("#{Themes::Service::UndoToken.issue('abc')}x")
  end

  test "a blank token reads as nil" do
    assert_nil Themes::Service::UndoToken.read("")
    assert_nil Themes::Service::UndoToken.read(nil)
  end

  test "an expired token reads as nil" do
    token = Themes::Service::UndoToken.issue("abc")

    travel(11.minutes) { assert_nil Themes::Service::UndoToken.read(token) }
  end
end
