require "test_helper"

class Themes::Service::UndoTokenTest < ActiveSupport::TestCase
  test "reads back the name, slug, inputs and published time" do
    theme = themes(:zinc)
    snapshot = Themes::Service::UndoToken.read(Themes::Service::UndoToken.issue(theme))

    assert_equal [ theme.name, theme.slug, theme.inputs ], snapshot.values_at("name", "slug", "inputs")
  end

  test "reads back the published time" do
    theme = themes(:zinc)
    theme.update!(published_at: Time.zone.parse("2026-11-01 10:00"))
    snapshot = Themes::Service::UndoToken.read(Themes::Service::UndoToken.issue(theme))

    assert_equal theme.published_at, Time.zone.parse(snapshot["published_at"].to_s)
  end

  test "a forged token reads as nil" do
    assert_nil Themes::Service::UndoToken.read("#{Themes::Service::UndoToken.issue(themes(:zinc))}x")
  end

  test "a blank token reads as nil" do
    assert_nil Themes::Service::UndoToken.read("")
    assert_nil Themes::Service::UndoToken.read(nil)
  end

  test "an expired token reads as nil" do
    token = Themes::Service::UndoToken.issue(themes(:zinc))

    travel(11.minutes) { assert_nil Themes::Service::UndoToken.read(token) }
  end
end
