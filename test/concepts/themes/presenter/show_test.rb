require "test_helper"

class Themes::Presenter::ShowTest < ActiveSupport::TestCase
  setup { @show = Themes::Presenter::Show.new(themes(:zinc)) }

  test "sections put the brand variables first under their own subheading" do
    brand, other = @show.sections.map(&:rows)

    assert_equal [ "Brand", "Everything else" ], @show.sections.map(&:heading)
    assert_equal %w[--primary --primary-foreground --ring], brand.map(&:name)
    assert_equal Chadcn::Theme::REQUIRED.size + Chadcn::Theme::ROOT_ONLY.size, brand.size + other.size
    assert_empty brand.map(&:name) & other.map(&:name)
  end

  test "rows carry a label and the hex of each color value" do
    primary = @show.sections.flat_map(&:rows).find { |row| row.name == "--primary" }
    radius = @show.sections.flat_map(&:rows).find { |row| row.name == "--radius" }

    assert_equal "Brand color", primary.label
    assert_equal Themes::Oklch.parse(themes(:zinc).light["primary"]).to_hex, primary.light_readable
    assert_nil radius.light_readable
  end

  test "one row per variable, radius has no swatch" do
    rows = @show.sections.flat_map(&:rows)
    radius = rows.find { |row| row.name == "--radius" }

    assert_equal Chadcn::Theme::REQUIRED.size + Chadcn::Theme::ROOT_ONLY.size, rows.size
    assert_nil radius.light_style
    assert_nil radius.dark_style
    assert_equal "background-color: oklch(1 0 0)", rows.find { |row| row.name == "--background" }.light_style
  end

  test "only a fresh theme's edit link opts out of prefetch" do
    assert_empty @show.edit_link_data
    assert_equal({ turbo_prefetch: "false" }, Themes::Presenter::Show.new(themes(:zinc), fresh: true).edit_link_data)
  end

  test "the delete label names the theme" do
    assert_equal "Delete Zinc", @show.delete_label
  end

  test "the summary says whether the theme is published and how many variables it has" do
    count = Chadcn::Theme::REQUIRED.size + Chadcn::Theme::ROOT_ONLY.size
    theme = themes(:zinc)

    assert_equal "Not published, #{count} variables.", Themes::Presenter::Show.new(Theme.new(light: theme.light, dark: theme.dark)).summary
    assert_equal "Published, #{count} variables.", Themes::Presenter::Show.new(Theme.new(light: theme.light, dark: theme.dark, published_at: Time.current)).summary
  end
end
