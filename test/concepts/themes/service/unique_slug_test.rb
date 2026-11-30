require "test_helper"

class Themes::Service::UniqueSlugTest < ActiveSupport::TestCase
  test "a free base is returned as it is" do
    assert_equal "brand-new", Themes::Service::UniqueSlug.call("brand-new")
  end

  test "a taken base takes the first free -N from 2" do
    taken = themes(:zinc).slug

    assert_equal "#{taken}-2", Themes::Service::UniqueSlug.call(taken)
  end

  test "skips the -N suffixes that are taken too" do
    taken = themes(:zinc).slug
    Theme.create!(themes(:zinc).attributes.except("id").merge("slug" => "#{taken}-2"))

    assert_equal "#{taken}-3", Themes::Service::UniqueSlug.call(taken)
  end
end
