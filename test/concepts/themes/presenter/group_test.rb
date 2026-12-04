require "test_helper"

class Themes::Presenter::GroupTest < ActiveSupport::TestCase
  setup { @theme = themes(:zinc) }

  test "the groups partition the gem's variable set without dropping or inventing one" do
    covered = %w[brand surfaces charts sidebar].flat_map { |key| Themes::Presenter::Group.new(@theme, key: key).variables }

    assert_equal Chadcn::Theme::REQUIRED.sort, covered.sort
    assert_equal [ "radius" ], Themes::Presenter::Group.new(@theme, key: "radius").variables
    assert_equal Themes::Presenter::Group::KEYS, Themes::Presenter::Group.all(@theme).map(&:key)
  end

  test "the sidebar group of the brand variables keeps the name Brand color" do
    assert_equal "Brand color", Themes::Presenter::Group.new(@theme, key: "brand").label
  end

  test "an unknown group is refused" do
    assert_raises(ArgumentError) { Themes::Presenter::Group.new(@theme, key: "nope") }
  end

  test "rows carry the light and dark value of each variable with a swatch" do
    row = Themes::Presenter::Group.new(@theme, key: "brand").rows.find { |candidate| candidate.name == "--primary" }

    assert_equal @theme.light["primary"], row.light
    assert_equal @theme.dark["primary"], row.dark
    assert_equal "background-color: #{@theme.light['primary']}", row.light_style
  end

  test "rows name the variable in words and carry the hex beside the oklch value" do
    row = Themes::Presenter::Group.new(@theme, key: "brand").rows.find { |candidate| candidate.name == "--primary" }

    assert_equal "Brand color", row.label
    assert_equal Themes::Oklch.parse(@theme.light["primary"]).to_hex, row.light_readable
    assert_equal Themes::Oklch.parse(@theme.dark["primary"]).to_hex, row.dark_readable
  end

  test "the brand variables are the ones the brand group lists" do
    assert Themes::Presenter::Group.brand?("primary")
    assert_not Themes::Presenter::Group.brand?("background")
  end

  test "rows link to the theme page under All values" do
    assert_equal "/themes/#{@theme.id}#all-values", Themes::Presenter::Group.new(@theme, key: "brand").values_path
  end

  test "an unsaved theme has no All values link" do
    assert_nil Themes::Presenter::Group.new(Theme.new(light: @theme.light, dark: @theme.dark), key: "brand").values_path
  end

  test "the brand group exposes the primary as the three numbers the sliders move" do
    group = Themes::Presenter::Group.new(@theme, key: "brand")

    assert_equal "Black", group.summary
    assert_in_delta 0.21, group.lightness
    assert_in_delta 0.006, group.chroma
    assert_in_delta 285.885, group.hue
  end

  test "a primary that is not a color falls back to a neutral midpoint instead of failing the editor" do
    @theme.inputs = { "primary" => "blue" }
    group = Themes::Presenter::Group.new(@theme, key: "brand")

    assert_in_delta 0.5, group.lightness
    assert_in_delta 0.0, group.chroma
  end

  test "radius and tint read the stored values or the rule's default" do
    assert_in_delta 0.625, Themes::Presenter::Group.new(@theme, key: "radius").radius_rem
    assert_equal "0.625rem", Themes::Presenter::Group.new(@theme, key: "radius").summary
    assert_in_delta Themes::Service::Harmony::DEFAULTS[:tint], Themes::Presenter::Group.new(@theme, key: "surfaces").tint
  end

  test "the tint hint names the percent up to which the light page and cards stay white" do
    start = (Themes::Service::Harmony::SURFACE_TINT_START * 100).round

    assert_equal "How much of your brand color the backgrounds and borders pick up. In light mode, the page and cards stay white up to #{start}% and take the color above it.",
                 Themes::Presenter::Group.new(@theme, key: "surfaces").tint_hint
  end

  test "advanced fields list the overridable variables of a mode and mark the overridden ones" do
    @theme.inputs = { "primary" => "oklch(0.55 0.2 250)", "overrides" => { "light" => { "ring" => "oklch(0.6 0.1 30)", "chart-1" => "" } } }
    group = Themes::Presenter::Group.new(@theme, key: "advanced")
    light = group.overrides("light")
    ring = light.find { |field| field.name == "--ring" }

    assert_predicate ring, :overridden?
    assert_equal "oklch(0.6 0.1 30)", ring.value
    assert_equal "theme[inputs][overrides][light][ring]", ring.field_name
    assert_equal "oklch(0.705 0.015 286.067)", ring.derived
    refute_predicate light.find { |field| field.name == "--chart-1" }, :overridden?
    refute_includes light.map(&:name), "--destructive"
    assert_equal "1 overridden", group.summary
    refute_includes group.overrides("dark").map(&:name), "--radius"
  end

  test "advanced fields lead with what the variable colors, the CSS name beside it" do
    labels = Themes::Presenter::Group.new(@theme, key: "advanced").overrides("light").to_h { |field| [ field.name, field.label ] }

    assert_equal "Borders", labels["--border"]
    assert_equal "Card text", labels["--card-foreground"]
    assert_equal "Chart color 3", labels["--chart-3"]
    assert_equal "Sidebar brand text", labels["--sidebar-primary-foreground"]
    assert_equal "Corner radius", labels["--radius"]
    refute(labels.any? { |name, label| label == name.delete_prefix("--") }, "a variable fell back to its CSS name")
  end

  test "the brand summary names the color in plain words, never the oklch string" do
    {
      "oklch(0.55 0.2 250)" => "Blue", "oklch(0.35 0.15 250)" => "Dark blue", "oklch(0.85 0.1 250)" => "Light blue",
      "oklch(0.6 0.22 25)" => "Red", "oklch(0.7 0.18 60)" => "Orange", "oklch(0.85 0.17 95)" => "Light yellow",
      "oklch(0.6 0.17 145)" => "Green", "oklch(0.7 0.12 190)" => "Teal", "oklch(0.55 0.25 300)" => "Purple",
      "oklch(0.65 0.22 355)" => "Pink", "oklch(0.55 0.002 0)" => "Gray", "oklch(0.97 0 0)" => "White"
    }.each do |primary, name|
      theme = Theme.new(light: @theme.light.merge("primary" => primary), dark: @theme.dark, inputs: { "primary" => primary })

      assert_equal name, Themes::Presenter::Group.new(theme, key: "brand").summary, primary
    end
  end

  test "the other groups say what they change, not how many variables they hold" do
    summaries = %w[surfaces charts sidebar].map { |key| Themes::Presenter::Group.new(@theme, key: key).summary }

    assert_equal [ "Tint page and card colors", "Five chart colors", "Sidebar colors" ], summaries
    summaries.each { |summary| refute_match(/variable|oklch/, summary) }
  end

  test "Backgrounds says it tints; Advanced says it sets an exact color" do
    assert_equal "Tint the page and card colors.", Themes::Presenter::Group.new(@theme, key: "surfaces").description
    assert_equal "Set an exact color by hex; the others keep following the rule.", Themes::Presenter::Group.new(@theme, key: "advanced").description
  end

  test "without overrides the advanced summary says what the group is for" do
    assert_equal "Set a border or any color by hex", Themes::Presenter::Group.new(@theme, key: "advanced").summary
  end

  test "advanced lists primary, border and ring first, then the rest, radius last" do
    names = Themes::Presenter::Group.new(@theme, key: "advanced").overrides("light").map(&:name)

    assert_equal %w[--primary --border --ring], names.first(3)
    assert_equal "--radius", names.last
    assert_equal Themes::Presenter::Group.new(@theme, key: "advanced").variables.size - 1, names.size
    assert_equal names.uniq, names
  end

  test "a group's trigger id is the one panel links name" do
    assert_equal "group-advanced-trigger", Themes::Presenter::Group.new(@theme, key: "advanced").trigger_id
    assert_equal Themes::Presenter::Group.trigger_id("surfaces"), Themes::Presenter::Group.new(@theme, key: "surfaces").trigger_id
  end

  test "only the groups of read-only rows point to Advanced" do
    pinnable = Themes::Presenter::Group.all(@theme).select(&:pinnable?).map(&:key)

    assert_equal %w[surfaces charts sidebar], pinnable
  end

  test "only brand, surfaces, charts and sidebar list their variables in the panel" do
    listing = Themes::Presenter::Group.all(@theme).select(&:lists_rows?).map(&:key)

    assert_equal %w[brand surfaces charts sidebar], listing
  end

  test "the brand swatch id is the stream target of the brand swatch" do
    assert_equal "brand-swatch", Themes::Presenter::Group.new(@theme, key: "brand").swatch_id
  end

  test "controls ids are the stream targets of the brand and advanced panels" do
    assert_equal "brand-controls", Themes::Presenter::Group.new(@theme, key: "brand").controls_id
    assert_equal "advanced-overrides", Themes::Presenter::Group.new(@theme, key: "advanced").controls_id
  end

  test "the brand hex is the typed one while the primary is still that color, else the closest hex" do
    @theme.inputs = { "primary" => Themes::Oklch.parse("#1d4ed8").to_s, "primary_hex" => "#1d4ed8" }
    group = Themes::Presenter::Group.new(@theme, key: "brand")

    assert_equal "#1d4ed8", group.hex

    @theme.inputs = { "primary" => "oklch(0.55 0.2 250)", "primary_hex" => "#1d4ed8" }

    assert_equal Themes::Oklch.parse("oklch(0.55 0.2 250)").to_hex, Themes::Presenter::Group.new(@theme, key: "brand").hex
  end

  test "an override's placeholder is the derived color as hex (with its opacity when translucent), or the derived value when it is not a color" do
    row = Themes::Presenter::Group::Override.new(mode: "light", name: "--ring", label: "Focus ring", derived: "oklch(1 0 0)", value: "", style: nil, field_name: "n", field_id: "i")

    assert_equal "#ffffff", row.placeholder
    assert_equal "not a color", row.with(derived: "not a color").placeholder
    assert_equal "#ffffff at 10% opacity", row.with(derived: "oklch(1 0 0 / 10%)").placeholder
  end
end
