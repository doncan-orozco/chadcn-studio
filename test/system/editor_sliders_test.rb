require "test_helper"
require "application_system_test_case"

class EditorSlidersTest < ApplicationSystemTestCase
  setup { visit edit_theme_path(themes(:zinc)) }

  test "the brand sliders are named and say their value in their own unit" do
    lightness = find(:testid, "primary-lightness").find("[role=slider]")
    chroma = find(:testid, "primary-chroma").find("[role=slider]")

    assert_equal "Lightness", lightness["aria-label"]
    assert_equal "#{spoken(lightness["aria-valuenow"].to_f * 100, 1)}%", lightness["aria-valuetext"]
    assert_equal spoken(chroma["aria-valuenow"].to_f, 3).to_s, chroma["aria-valuetext"]
    assert_match(/\A\d+°\z/, find(:testid, "primary-hue").find("[role=slider]")["aria-valuetext"])
  end

  test "the spoken value follows the slider" do
    thumb = find(:testid, "primary-lightness").find("[role=slider]")
    before = thumb["aria-valuetext"]
    thumb.execute_script("this.focus()")
    2.times { page.driver.browser.keyboard.type(:Right) }

    assert_no_selector "[data-testid=primary-lightness] [role=slider][aria-valuetext='#{before}']"
  end

  test "the neutral tint slider says its percent live, names its ends and is described by its hint" do
    find(:testid, "group-surfaces").click
    thumb = find(:testid, "neutral-tint").find("[role=slider]")
    before = find(:testid, "neutral-tint-value").text

    assert_match(/\A\d+%\z/, before)
    assert_equal before, thumb["aria-valuetext"]
    assert_equal "neutral-tint-hint", thumb["aria-describedby"]
    within(:testid, "neutral-tint-ends") { assert_text "Gray" and assert_text "Brand color" }
    thumb.execute_script("this.focus()")
    page.driver.browser.keyboard.type(:Right)

    assert_no_selector "[data-testid=neutral-tint-value]", text: before
    assert_selector "[data-testid=neutral-tint] [role=slider][aria-valuetext='#{find(:testid, "neutral-tint-value").text}']"
  end

  test "one step up from the default tint colors the preview's page and cards" do
    white = %w[--background --card].index_with { "oklch(1 0 0)" }

    assert_equal white, preview_surfaces

    find(:testid, "group-surfaces").click
    find(:testid, "neutral-tint").find("[role=slider]").execute_script("this.focus()")
    page.driver.browser.keyboard.type(:Right)

    assert_selector :testid, "neutral-tint-value", exact_text: "45%"
    # The style arrives after a derivation round trip, which outlasts the default wait on a loaded machine.
    assert_selector :testid, "preview-root", style: /--background: oklch\(0\.99\d 0\.00[1-9]/, wait: 10
    surfaces = preview_surfaces

    assert_equal [ surfaces["--background"] ], surfaces.values.uniq
  end

  test "the Surfaces popover holds its slider and its values inside its box" do
    find(:testid, "group-surfaces").click

    assert_selector :testid, "group-surfaces-panel"
    overflowing = page.evaluate_script(<<~JS)
      (() => {
        const panel = document.querySelector("[data-testid=group-surfaces-panel]")
        const box = panel.getBoundingClientRect()
        const outside = [...panel.querySelectorAll("*")].filter((el) => {
          const r = el.getBoundingClientRect()
          return r.width > 0 && (r.right > box.right + 1 || r.left < box.left - 1)
        })
        return outside.length + Math.max(0, panel.scrollWidth - panel.clientWidth)
      })()
    JS

    assert_equal 0, overflowing
  end

  private

  def preview_surfaces
    %w[--background --card].index_with { |name| evaluate_script("arguments[0].style.getPropertyValue('#{name}')", find(:testid, "preview-root")).strip }
  end

  # Mirrors Number(x.toFixed(d)) in slider_speech_controller.js: 21.0 is "21", 48.8 is "48.8".
  def spoken(value, digits)
    rounded = value.round(digits)
    rounded == rounded.to_i ? rounded.to_i : rounded
  end
end
