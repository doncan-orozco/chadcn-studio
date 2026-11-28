require "test_helper"

class Components::Editor::VariableRowsTest < ActiveSupport::TestCase
  Row = Struct.new(:name, :label, :light, :dark, :light_style, :dark_style, :light_readable, :dark_readable, keyword_init: true)

  LIGHT = "oklch(0.488 0.243 264.376)"
  DARK = "oklch(0.62 0.2 264)"

  setup do
    @page = render_rows(row)
  end

  test "names which value is Light and which is Dark on the same line as the value" do
    item = @page.find("li")

    { "light" => "Light", "dark" => "Dark" }.each do |mode, label|
      line = item.find("[data-value=#{mode}]").find(:xpath, "ancestor::span[contains(@class, 'flex')][1]")

      assert line.text.start_with?(label), "expected the #{mode} line to start with #{label}, got #{line.text.inspect}"
    end
  end

  test "shows the hex alone and keeps the stored oklch as the hover title" do
    assert_equal "#1d4ed8", @page.find("[data-value=light]").text
    assert_equal "#60a5fa", @page.find("[data-value=dark]").text
    assert_includes @page.find("[data-value=light]")[:title], LIGHT
    assert_no_match(/oklch/, @page.find("li").text)
  end

  test "renders a swatch only for the mode that has a style" do
    page = render_rows(row(dark_style: nil))

    assert page.has_selector?("[role=img][aria-label='Light --primary']", count: 1)
    assert page.has_no_selector?("[role=img][aria-label='Dark --primary']")
  end

  test "names the variable in words with the CSS name beside it" do
    heading = @page.find("li > div", match: :first)

    assert_equal %w[Brand\ color --primary], heading.all("span").map(&:text)
  end

  test "a value that is not a color shows as stored" do
    page = render_rows(row(light: "0.625rem", dark: "Same as light", light_readable: nil, dark_readable: nil))

    assert_equal "0.625rem", page.find("[data-value=light]").text
    assert_equal "Same as light", page.find("[data-value=dark]").text
  end

  private

  def row(**overrides)
    Row.new(name: "--primary", label: "Brand color", light: LIGHT, dark: DARK, light_style: "background-color: #{LIGHT}", dark_style: "background-color: #{DARK}",
            light_readable: "#1d4ed8", dark_readable: "#60a5fa", **overrides)
  end

  def render_rows(*rows)
    Capybara.string(Components::Editor::VariableRows.new(rows: rows).call)
  end
end
