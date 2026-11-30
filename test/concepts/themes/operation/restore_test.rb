require "test_helper"

class Themes::Operation::RestoreTest < ActiveSupport::TestCase
  test "brings the deleted theme back with the same palette, name, slug and published time" do
    theme = derived_theme
    theme.update!(published_at: Time.zone.parse("2026-11-01 10:00"))
    token = Themes::Service::UndoToken.issue(theme)
    expected = theme.attributes.slice("name", "slug", "light", "dark", "inputs", "published_at")
    theme.destroy!

    restored = Themes::Operation::Restore.new.call(token: token).value![:model]

    assert_equal expected, restored.attributes.slice(*expected.keys)
  end

  test "takes the next free slug when another theme has it now" do
    theme = derived_theme
    token = Themes::Service::UndoToken.issue(theme)

    assert_equal "#{theme.slug}-2", Themes::Operation::Restore.new.call(token: token).value![:model].slug
  end

  test "takes the third slug when the slug and its -2 are both taken" do
    theme = derived_theme
    token = Themes::Service::UndoToken.issue(theme)
    Theme.create!(theme.attributes.except("id").merge("slug" => "#{theme.slug}-2"))

    assert_equal "#{theme.slug}-3", Themes::Operation::Restore.new.call(token: token).value![:model].slug
  end

  test "a missing or forged token fails with :expired" do
    assert_equal :expired, Themes::Operation::Restore.new.call(token: nil).failure[:code]
    assert_equal :expired, Themes::Operation::Restore.new.call(token: "nope").failure[:code]
  end

  test "a palette that fails to derive keeps its failure code and saves nothing" do
    token = Themes::Service::UndoToken.issue(themes(:zinc))
    derive = Struct.new(:outcome) { def call(**) = outcome }.new(Dry::Monads::Failure(code: :contrast, errors: [ "light: --primary on --background is 2:1" ]))

    assert_no_difference("Theme.count") do
      failure = Themes::Operation::Restore.new(derive: derive).call(token: token).failure

      assert_equal :contrast, failure[:code]
      assert_equal [ "light: --primary on --background is 2:1" ], failure[:errors]
    end
  end

  private

  # A theme the app derived (the fixtures hold hand-written palettes), with a pinned variable to prove overrides survive.
  def derived_theme
    created = Themes::Operation::Create.new.call(name: "Sunset", primary: "oklch(0.7 0.15 40)").value![:model]
    Themes::Operation::Update.new.call(model: created, params: { "inputs" => { "overrides" => { "light" => { "accent" => "oklch(0.8 0.1 90)" } } } }).value![:model]
  end
end
