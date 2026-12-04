require "test_helper"

class Themes::Presenter::VariableTest < ActiveSupport::TestCase
  test "every variable has a label of its own, not its CSS name" do
    Chadcn::Theme::REQUIRED.each { |variable| assert_not_equal variable, Themes::Presenter::Variable.label(variable) }
  end

  test "a text variable is named for the surface it sits on" do
    assert_equal "Card text", Themes::Presenter::Variable.label("card-foreground")
    assert_equal "Chart color 3", Themes::Presenter::Variable.label("chart-3")
    assert_equal "not-a-variable", Themes::Presenter::Variable.label("not-a-variable")
  end

  test "readable is the hex, with the opacity beside a translucent color, and nil for what is not a color" do
    assert_equal "#ffffff", Themes::Presenter::Variable.readable("oklch(1 0 0)")
    assert_equal "#ffffff at 10% opacity", Themes::Presenter::Variable.readable("oklch(1 0 0 / 10%)")
    assert_nil Themes::Presenter::Variable.readable("0.625rem")
  end

  test "a value that is not a color has no hex" do
    assert_nil Themes::Presenter::Variable.hex("0.625rem")
    assert_nil Themes::Presenter::Variable.hex("oklch(1 0 0 / 10%)")
  end

  test "a row reads the wrapped theme and carries the label and the hex beside each oklch value" do
    theme = themes(:zinc)
    row = Themes::Presenter::Variable.new(theme).row("primary")

    assert_equal [ "--primary", "Brand color" ], [ row.name, row.label ]
    assert_equal Themes::Oklch.parse(theme.light["primary"]).to_hex, row.light_readable
    assert_equal Themes::Oklch.parse(theme.dark["primary"]).to_hex, row.dark_readable
    assert_equal "background-color: #{theme.dark['primary']}", row.dark_style
  end

  test "rows keep the order they are asked for" do
    assert_equal %w[--ring --primary], Themes::Presenter::Variable.new(themes(:zinc)).rows(%w[ring primary]).map(&:name)
  end

  test "a variable only light has is said to be the same in dark, not left blank" do
    theme = themes(:zinc)
    row = Themes::Presenter::Variable.new(theme).row("radius")

    assert_equal theme.light["radius"], row.light
    assert_equal "Same as light", row.dark
    assert_nil row.dark_style
    assert_nil row.dark_readable
  end

  test "a row's values are light then dark, each with its caption, hex, titles, style and swatch name" do
    theme = themes(:zinc)
    light, dark = Themes::Presenter::Variable.new(theme).row("primary").values
    hex = Themes::Oklch.parse(theme.dark["primary"]).to_hex

    assert_equal %w[light dark], [ light.mode, dark.mode ]
    assert_equal %w[Light Dark], [ light.caption, dark.caption ]
    assert_equal hex, dark.text
    assert_equal "Dark --primary: #{theme.dark['primary']}", dark.title
    assert_equal "background-color: #{theme.dark['primary']}", dark.style
    assert_equal [ "Dark Brand color", "Dark --primary" ], [ dark.swatch_label, dark.swatch_title ]
    assert_equal "Light --primary: #{theme.light['primary']}", light.title
  end

  test "a value that is not a color reads as stored, titled by the CSS name alone, without a style" do
    theme = themes(:zinc)
    light, dark = Themes::Presenter::Variable.new(theme).row("radius").values

    assert_equal [ theme.light["radius"], "Same as light" ], [ light.text, dark.text ]
    assert_equal [ "Light --radius", "Dark --radius" ], [ light.title, dark.title ]
    assert_nil light.style
    assert_nil dark.style
  end
end
