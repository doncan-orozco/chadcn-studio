require "test_helper"

class Themes::Service::SlugPersisterTest < ActiveSupport::TestCase
  test "saves the theme under the base slug when free" do
    theme = build_theme

    assert Themes::Service::SlugPersister.call(theme, "fresh")
    assert_equal "fresh", theme.reload.slug
  end

  test "takes the next free slug when the base is taken" do
    taken = themes(:zinc).slug
    theme = build_theme

    assert Themes::Service::SlugPersister.call(theme, taken)
    assert_equal "#{taken}-2", theme.slug
  end

  test "a lost slug race retries with the next free slug" do
    theme = build_theme
    calls = 0
    theme.define_singleton_method(:save) do |*|
      calls += 1
      raise ActiveRecord::RecordNotUnique, "race" if calls == 1

      super()
    end

    assert Themes::Service::SlugPersister.call(theme, "raced")
    assert_equal 2, calls
  end

  test "a persistent unique violation is raised after the attempts" do
    theme = build_theme
    theme.define_singleton_method(:save) { |*| raise ActiveRecord::RecordNotUnique, "race" }

    assert_raises(ActiveRecord::RecordNotUnique) { Themes::Service::SlugPersister.call(theme, "raced") }
  end

  test "an invalid theme is not saved and carries its errors" do
    theme = build_theme(name: "")

    assert_not Themes::Service::SlugPersister.call(theme, "fresh")
    assert_predicate theme.errors[:name], :present?
  end

  private

  def build_theme(name: "Fresh")
    source = themes(:zinc)
    Theme.new(name: name, light: source.light, dark: source.dark, inputs: source.inputs)
  end
end
