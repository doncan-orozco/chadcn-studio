require "test_helper"

class Themes::Operation::RestoreTest < ActiveSupport::TestCase
  setup { @store = ActiveSupport::Cache::MemoryStore.new }

  test "brings the deleted theme back with the same palette, name, slug and published time" do
    theme = derived_theme
    theme.update!(published_at: Time.zone.parse("2026-11-01 10:00"))
    token = stash(theme)
    expected = theme.attributes.slice("name", "slug", "light", "dark", "inputs", "published_at")
    theme.destroy!

    restored = restore.call(token: token).value![:model]

    assert_equal expected, restored.attributes.slice(*expected.keys)
  end

  test "takes the next free slug when another theme has it now" do
    theme = derived_theme
    token = stash(theme)

    assert_equal "#{theme.slug}-2", restore.call(token: token).value![:model].slug
  end

  test "takes the third slug when the slug and its -2 are both taken" do
    theme = derived_theme
    token = stash(theme)
    Theme.create!(theme.attributes.except("id").merge("slug" => "#{theme.slug}-2"))

    assert_equal "#{theme.slug}-3", restore.call(token: token).value![:model].slug
  end

  test "the snapshot is claimed once: a replay finds it gone" do
    token = stash(themes(:zinc))

    assert_predicate restore.call(token: token), :success?
    assert_equal :expired, restore.call(token: token).failure[:code]
  end

  test "a valid token whose snapshot left the store fails with :expired" do
    token = Themes::Service::UndoToken.issue("gone")

    assert_equal :expired, restore.call(token: token).failure[:code]
  end

  test "a store whose delete does not confirm gives no snapshot: :expired and nothing saved" do
    token = stash(themes(:zinc))
    @store.define_singleton_method(:delete) { |*| false }

    assert_no_difference("Theme.count") { assert_equal :expired, restore.call(token: token).failure[:code] }
  end

  test "a malformed cached snapshot fails with :expired" do
    @store.write(Themes::Service::UndoToken.store_key("bad"), "not a snapshot")

    assert_no_difference("Theme.count") { assert_equal :expired, restore.call(token: Themes::Service::UndoToken.issue("bad")).failure[:code] }
  end

  test "a missing or forged token fails with :expired" do
    assert_equal :expired, restore.call(token: nil).failure[:code]
    assert_equal :expired, restore.call(token: "nope").failure[:code]
  end

  test "a palette that fails to derive keeps its failure code and saves nothing" do
    token = stash(themes(:zinc))
    derive = Struct.new(:outcome) { def call(**) = outcome }.new(Dry::Monads::Failure(code: :contrast, errors: [ "light: --primary on --background is 2:1" ]))

    assert_no_difference("Theme.count") do
      failure = restore(derive: derive).call(token: token).failure

      assert_equal :contrast, failure[:code]
      assert_equal [ "light: --primary on --background is 2:1" ], failure[:errors]
    end
  end

  private

  def restore(**) = Themes::Operation::Restore.new(store: @store, **)

  def stash(theme)
    @store.write(Themes::Service::UndoToken.store_key("k#{theme.id}"), Themes::Service::UndoToken.snapshot(theme))
    Themes::Service::UndoToken.issue("k#{theme.id}")
  end

  # A theme the app derived (the fixtures hold hand-written palettes), with a pinned variable to prove overrides survive.
  def derived_theme
    created = Themes::Operation::Create.new.call(name: "Sunset", primary: "oklch(0.7 0.15 40)").value![:model]
    Themes::Operation::Update.new.call(model: created, params: { "inputs" => { "overrides" => { "light" => { "accent" => "oklch(0.8 0.1 90)" } } } }).value![:model]
  end
end
