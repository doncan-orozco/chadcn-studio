require "test_helper"

class Themes::Operation::DestroyTest < ActiveSupport::TestCase
  # Records every write and answers with `accepts`.
  class RecordingStore
    attr_reader :writes

    def initialize(accepts: true)
      @accepts = accepts
      @writes = []
    end

    def write(key, value, **options)
      @writes << [ key, value, options ]
      @accepts
    end
  end

  setup { @store = ActiveSupport::Cache::MemoryStore.new }

  test "removes the theme and its generations" do
    theme = themes(:zinc)
    theme.generations.create!(prompt: "calm") if theme.generations.none?

    assert_difference("Theme.count", -1) { destroy(theme).value! }
    assert_empty Generation.where(theme_id: theme.id)
  end

  test "keeps the snapshot in the store under the key the returned token carries" do
    theme = themes(:zinc)
    key = Themes::Service::UndoToken.read(destroy(theme).value![:undo_token])

    assert_equal theme.slug, @store.read(Themes::Service::UndoToken.store_key(key))["slug"]
  end

  test "a store that refuses the write still destroys, with no undo token" do
    refusing = RecordingStore.new(accepts: false)
    theme = themes(:zinc)

    assert_difference("Theme.count", -1) do
      assert_nil Themes::Operation::Destroy.new(store: refusing).call(model: theme).value![:undo_token]
    end
    assert_equal 1, refusing.writes.size
  end

  test "a refused destroy fails with :not_destroyed and stores nothing" do
    theme = themes(:zinc)
    theme.define_singleton_method(:destroy) { false }

    store = RecordingStore.new

    assert_equal :not_destroyed, Themes::Operation::Destroy.new(store: store).call(model: theme).failure[:code]
    assert_empty store.writes
  end

  private

  def destroy(theme) = Themes::Operation::Destroy.new(store: @store).call(model: theme)
end
