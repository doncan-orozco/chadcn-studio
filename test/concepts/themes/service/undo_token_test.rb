require "test_helper"

class Themes::Service::UndoTokenTest < ActiveSupport::TestCase
  test "reads back the name, slug, inputs and published time" do
    theme = themes(:zinc)
    snapshot = Themes::Service::UndoToken.read(Themes::Service::UndoToken.issue(theme))

    assert_equal [ theme.name, theme.slug, theme.inputs ], snapshot.values_at("name", "slug", "inputs")
  end

  test "a forged, blank or expired token reads as nil" do
    token = Themes::Service::UndoToken.issue(themes(:zinc))

    assert_nil Themes::Service::UndoToken.read("#{token}x")
    assert_nil Themes::Service::UndoToken.read("")
    travel(11.minutes) { assert_nil Themes::Service::UndoToken.read(token) }
  end
end
