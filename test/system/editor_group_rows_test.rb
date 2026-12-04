require "test_helper"
require "application_system_test_case"

# The editor sidebar's theme group rows: each is a dialog trigger with a visible focus ring, and its trailing chevron
# stays inside the row however long the summary under the label is.
class EditorGroupRowsTest < ApplicationSystemTestCase
  # Every group but the brand one, which sits open at the top of the sidebar.
  ROWS = (Themes::Presenter::Group::KEYS - [ "brand" ]).freeze
  LONG_SUMMARY = ("A summary far longer than the sidebar is wide " * 4).freeze
  private_constant :ROWS, :LONG_SUMMARY

  setup { visit edit_theme_path(themes(:zinc)) }

  test "a group row is a dialog trigger that names its panel once open" do
    trigger = find(:testid, "group-surfaces")

    assert_equal "dialog", trigger["aria-haspopup"]
    assert_equal "false", trigger["aria-expanded"]
    assert_nil trigger["aria-controls"]
    trigger.click

    assert_selector :testid, "group-surfaces-panel"
    assert_equal "true", trigger["aria-expanded"]
    assert_equal find(:testid, "group-surfaces-panel")["id"], trigger["aria-controls"]
  end

  test "a group row reached by keyboard shows its focus ring" do
    trigger = find(:testid, "group-surfaces")

    assert_includes trigger[:class].split, "focus-visible:ring-2"
    assert_includes trigger[:class].split, "ring-sidebar-ring"
    execute_script("arguments[0].focus()", find(:testid, "group-radius"))
    page.driver.browser.keyboard.type([ :Shift, :Tab ])

    assert trigger.evaluate_script("this.matches(':focus-visible')"), "Shift+Tab from Radius did not reach the row above"
    assert_not_equal "none", trigger.evaluate_script("getComputedStyle(this).boxShadow")
  end

  test "every group row keeps its chevron inside the row" do
    ROWS.each { |key| assert_chevron_inside(find(:testid, "group-#{key}"), key) }
  end

  test "a long summary is truncated before the chevron instead of overflowing the row" do
    trigger = find(:testid, "group-surfaces")
    summary = find_by_id("summary-surfaces")
    execute_script("arguments[0].textContent = arguments[1]", summary, LONG_SUMMARY)

    assert_operator summary.evaluate_script("this.scrollWidth"), :>, summary.evaluate_script("this.clientWidth")
    assert_operator trigger.evaluate_script("this.scrollWidth"), :<=, trigger.evaluate_script("this.clientWidth")
    assert_operator box_of(summary)["right"], :<=, box_of(trigger.find("svg.lucide-chevron-right"))["left"]
    assert_chevron_inside(trigger, "surfaces")
  end

  private

  def assert_chevron_inside(trigger, key)
    row = box_of(trigger)
    chevron = box_of(trigger.find("svg.lucide-chevron-right"))

    assert_operator chevron["width"], :>, 0, key
    assert_operator chevron["height"], :>, 0, key
    assert_operator chevron["left"], :>=, row["left"], key
    assert_operator chevron["right"], :<=, row["right"], key
    assert_operator chevron["top"], :>=, row["top"], key
    assert_operator chevron["bottom"], :<=, row["bottom"], key
  end

  def box_of(element) = element.evaluate_script("this.getBoundingClientRect().toJSON()")
end
