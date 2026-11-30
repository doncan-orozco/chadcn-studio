require "test_helper"

class Themes::Service::UniqueSlugTest < ActiveSupport::TestCase
  test "a free base is returned as it is" do
    assert_equal "sunset", Themes::Service::UniqueSlug.call("sunset", taken: [])
    assert_equal "sunset", Themes::Service::UniqueSlug.call("sunset", taken: %w[sunset-2 other])
  end

  test "a taken base takes the first free -N from 2" do
    assert_equal "sunset-2", Themes::Service::UniqueSlug.call("sunset", taken: %w[sunset])
  end

  test "skips the -N suffixes that are taken too" do
    assert_equal "sunset-3", Themes::Service::UniqueSlug.call("sunset", taken: %w[sunset sunset-2])
    assert_equal "sunset-2", Themes::Service::UniqueSlug.call("sunset", taken: %w[sunset sunset-3])
  end
end
