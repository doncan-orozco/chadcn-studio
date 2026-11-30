require "test_helper"

class Themes::Query::TakenSlugsTest < ActiveSupport::TestCase
  test "finds the base slug and its -suffixed slugs, nothing else" do
    source = themes(:zinc)
    %w[zinc-2 zincate zinc4].each { |slug| Theme.create!(source.attributes.except("id").merge("slug" => slug)) }

    assert_equal %w[zinc zinc-2], Themes::Query::TakenSlugs.call({ base: "zinc" }).pluck(:slug).sort
  end

  test "a wildcard in the base matches nothing but itself" do
    assert_empty Themes::Query::TakenSlugs.call({ base: "z%" })
  end

  test "honors a given scope" do
    assert_empty Themes::Query::TakenSlugs.call({ base: "zinc" }, scope: Theme.none)
  end
end
