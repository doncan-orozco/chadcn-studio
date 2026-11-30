require "test_helper"

class Themes::Operation::RestoreTest < ActiveSupport::TestCase
  test "brings the deleted theme back with the same palette, name, slug and published time" do
    theme = derived_theme
    theme.update!(published_at: Time.zone.parse("2026-11-01 10:00"))
    snapshot = Themes::Service::UndoToken.read(Themes::Service::UndoToken.issue(theme))
    expected = theme.attributes.slice("name", "slug", "light", "dark", "inputs", "published_at")
    theme.destroy!

    restored = Themes::Operation::Restore.new.call(snapshot: snapshot).value![:model]

    assert_equal expected, restored.attributes.slice(*expected.keys)
  end

  test "takes the next free slug when another theme has it now" do
    theme = derived_theme
    snapshot = Themes::Service::UndoToken.read(Themes::Service::UndoToken.issue(theme))

    assert_equal "#{theme.slug}-2", Themes::Operation::Restore.new.call(snapshot: snapshot).value![:model].slug
  end

  test "an empty snapshot fails with :expired" do
    assert_equal :expired, Themes::Operation::Restore.new.call(snapshot: nil).failure[:code]
  end

  private

  # A theme the app derived (the fixtures hold hand-written palettes), with a pinned variable to prove overrides survive.
  def derived_theme
    created = Themes::Operation::Create.new.call(name: "Sunset", primary: "oklch(0.7 0.15 40)").value![:model]
    Themes::Operation::Update.new.call(model: created, params: { "inputs" => { "overrides" => { "light" => { "accent" => "oklch(0.8 0.1 90)" } } } }).value![:model]
  end
end
