require "test_helper"
require "application_system_test_case"

class EditorRadiusTest < ApplicationSystemTestCase
  # `md:max-h-20` on the error list, in pixels.
  ERROR_LIST_CAP = 80
  private_constant :ERROR_LIST_CAP

  setup do
    visit edit_theme_path(themes(:zinc))
    find(:testid, "group-radius").click

    assert_selector :testid, "group-radius-panel"
  end

  # A person tunes a value by looking at the preview, so the open panel takes the sidebar column and nothing else.
  [ [ 1400, 1400 ], [ 1280, 800 ], [ 800, 800 ] ].each do |width, height|
    test "the open panel leaves the preview and the header actions uncovered at #{width}x#{height}" do
      page.current_window.resize_to(width, height)

      panel = box_of(find(:testid, "group-radius-panel"))
      column = box_of(find(:testid, "groups"))

      assert_operator panel["height"], :>, 0
      assert_in_delta column["left"], panel["left"], 1
      assert_in_delta column["width"], panel["width"], 1
      assert_operator panel["bottom"], :<=, height
      header_actions.each { |name, element| assert_not overlap?(panel, box_of(element)), "the panel covers #{name}" }
    end
  end

  [ [ 1280, 800 ], [ 800, 800 ], [ 768, 800 ] ].each do |width, height|
    test "the open Advanced panel starts below the rejected pairs and stays in the viewport at #{width}x#{height}" do
      page.current_window.resize_to(width, height)
      reject_four_pairs
      # Filling the fields scrolled the page; the errors are read from the top of it.
      execute_script("window.scrollTo(0, 0)")
      panel = box_of(find(:testid, "group-advanced-panel"))
      errors = box_of(find(:testid, "editor-errors"))
      list = find(:testid, "editor-error-list")

      assert_operator errors["height"], :>, 0
      assert_operator errors["top"], :>=, 0
      assert_not overlap?(panel, errors), "the panel covers the errors"
      assert_operator panel["top"], :>=, errors["bottom"]
      assert_operator panel["height"], :>, 0
      assert_operator panel["bottom"], :<=, height
      assert_operator box_of(list)["height"], :<=, ERROR_LIST_CAP
      assert_operator list.evaluate_script("this.scrollHeight"), :>, list.evaluate_script("this.clientHeight")
      list.execute_script("this.scrollTop = this.scrollHeight")

      assert_operator list.evaluate_script("this.scrollTop"), :>, 0
      assert_operator box_of(list.all("li").last)["bottom"], :<=, box_of(list)["bottom"] + 1
    end
  end

  test "the keyboard reaches the capped error list, sees its ring and scrolls it at 768x800" do
    page.current_window.resize_to(768, 800)
    reject_four_pairs
    # The open panel loops its own Tab order, so the list is entered from outside: one Tab from the last header action before it.
    execute_script("arguments[0].focus()", header_actions.fetch("Delete"))
    page.driver.browser.keyboard.type(:Tab)
    list = find(:testid, "editor-error-list")

    assert_equal "Errors", list["aria-label"]
    assert list.evaluate_script("this === document.activeElement"), "Tab did not reach the error list"
    assert list.evaluate_script("this.matches(':focus-visible')")
    assert_not_equal "none", list.evaluate_script("getComputedStyle(this).boxShadow")
    assert_includes list[:class].split, "focus-visible:ring-[3px]"
    assert_includes list[:class].split, "focus-visible:ring-ring/50"
    assert_operator list.evaluate_script("this.scrollHeight"), :>, list.evaluate_script("this.clientHeight")
    assert_equal 0, list.evaluate_script("this.scrollTop")
    page.driver.browser.keyboard.type(:Down)

    assert_operator scrolled_offset_of(list), :>, 0
  end

  test "the label shows the live value and the number box follows the slider" do
    assert_equal "0.625rem", find(:testid, "radius-value").text
    find(:testid, "radius").find("[role=slider]").click
    page.driver.browser.keyboard.type(:Right)

    assert_equal "0.65rem", find(:testid, "radius-value").text
    assert_equal "0.65", find(:testid, "radius-number").value
    assert_equal "0.65rem", find(:testid, "radius").find("[role=slider]")["aria-valuetext"]
  end

  test "typing a radius keeps the focus in the number box" do
    box = find(:testid, "radius-number")
    box.fill_in with: "1"
    box.send_keys(:enter)

    assert_selector :testid, "radius-value", text: "1rem"
    assert_equal "radius-number", evaluate_script("document.activeElement.id")
  end

  test "tabbing out of a typed radius does not pull the focus back to the slider" do
    box = find(:testid, "radius-number")
    box.fill_in with: "1"
    box.send_keys(:tab)

    assert_selector :testid, "radius-value", text: "1rem"
    assert_not_equal "slider", evaluate_script("document.activeElement.getAttribute('role')")
  end

  test "a typed radius moves the slider and the preview, snapped to the step" do
    box = find(:testid, "radius-number")
    box.fill_in with: "1.17"
    box.send_keys(:enter)

    assert_selector :testid, "radius-value", text: "1.15rem"
    assert_equal "1.15", find(:testid, "radius").find("[role=slider]")["aria-valuenow"]
    assert_equal "1.15rem", evaluate_script("document.querySelector('[data-testid=preview-root]').style.getPropertyValue('--radius')")
    assert_equal "1.15rem", find_field("theme[inputs][radius]", type: :hidden, visible: :all).value
  end

  test "a radius being typed shows at once, before Enter or Tab, and the box keeps the typed text" do
    box = find(:testid, "radius-number")
    execute_script("const box = document.getElementById('radius-number'); box.value = ''; box.focus()")
    box.send_keys("1")

    assert_selector :testid, "radius-value", text: "1rem"
    assert_equal "1", find(:testid, "radius").find("[role=slider]")["aria-valuenow"]
    assert_equal "1rem", evaluate_script("document.querySelector('[data-testid=preview-root]').style.getPropertyValue('--radius')")
    assert_equal "1", box.value
  end

  test "typing a radius character by character never rewrites the box" do
    box = find(:testid, "radius-number")
    execute_script("const box = document.getElementById('radius-number'); box.value = ''; box.focus()")
    box.send_keys("0", ".", "7")

    assert_selector :testid, "radius-value", text: "0.7rem"
    assert_equal "0.7", box.value
  end

  test "the Radius row subtitle follows the typed value" do
    execute_script("const box = document.getElementById('radius-number'); box.value = ''; box.focus()")
    find(:testid, "radius-number").send_keys("1")

    assert_selector "#summary-radius", text: "1rem"
  end

  test "an off-step radius being typed keeps its text until the box is left" do
    box = find(:testid, "radius-number")
    execute_script("const box = document.getElementById('radius-number'); box.value = ''; box.focus()")
    box.send_keys("1", ".", "1", "7")

    assert_selector :testid, "radius-value", text: "1.15rem"
    assert_equal "1.17", box.value
    box.send_keys(:tab)

    assert_field "radius-number", with: "1.15"
  end

  test "Enter after typing an off-step radius snaps the box" do
    box = find(:testid, "radius-number")
    execute_script("const box = document.getElementById('radius-number'); box.value = ''; box.focus()")
    box.send_keys("1", ".", "1", "7", :enter)

    assert_selector :testid, "radius-value", text: "1.15rem"
    assert_field "radius-number", with: "1.15"
    assert_equal "radius-number", evaluate_script("document.activeElement.id")
  end

  test "typing the current value changes nothing" do
    box = find(:testid, "radius-number")
    box.send_keys(:up)

    assert_selector :testid, "radius-value", text: "0.65rem"
    box.fill_in with: "0.65"
    box.send_keys(:enter)

    assert_equal "0.65rem", find(:testid, "radius-value").text
    assert_equal "0.65", find(:testid, "radius").find("[role=slider]")["aria-valuenow"]
  end

  test "a typed value just below an off-grid radius lands on it" do
    box = find(:testid, "radius-number")
    box.fill_in with: "0.6"
    box.send_keys(:enter)

    assert_selector :testid, "radius-value", text: "0.6rem"
  end

  test "a typed radius past the range stops at the end of the slider" do
    find(:testid, "radius-number").fill_in with: "9"
    find(:testid, "radius-number").send_keys(:enter)

    assert_selector :testid, "radius-value", text: "1.5rem"
  end

  test "the number box never blocks Save, whatever the stored radius is" do
    fill_in "Name", with: "Renamed"
    click_on "Save theme"

    assert_text "Renamed Zinc to Renamed"
  end

  private

  # Four text colors set to white in Advanced: the derivation is rejected with more messages than the capped list shows at once.
  def reject_four_pairs
    find(:testid, "group-radius-panel").send_keys(:escape)

    assert_no_selector :testid, "group-radius-panel"
    find(:testid, "group-advanced").click
    %w[card-foreground popover-foreground muted-foreground foreground].each { |name| fill_in "override-light-#{name}", with: "oklch(1 0 0)" }
    find_field("override-light-foreground").send_keys(:enter)

    assert_selector "#editor-errors li", minimum: 4
  end

  # Keyboard scrolling is animated: read once the offset has left the top, or after two seconds of frames.
  def scrolled_offset_of(element)
    evaluate_async_script(<<~JS, element)
      const [element, done] = arguments
      const deadline = performance.now() + 2000
      const read = () => element.scrollTop > 0 || performance.now() > deadline ? done(element.scrollTop) : requestAnimationFrame(read)
      read()
    JS
  end

  def header_actions
    {
      "preview" => find(:testid, "preview-root"), "preview mode" => find(:testid, "preview-mode"), "Publish" => find(:testid, "publish-toggle"),
      "Export" => find(:testid, "export"), "Delete" => find(:element, "button", "aria-label": "Delete #{themes(:zinc).name}"), "Save" => find_button("Save theme")
    }
  end

  # Measured once the element's own animations (a panel zooms in) have ended.
  def box_of(element)
    evaluate_async_script(<<~JS, element)
      const [element, done] = arguments
      Promise.allSettled(element.getAnimations().map((animation) => animation.finished)).then(() => {
        const { top, right, bottom, left, width, height } = element.getBoundingClientRect()
        done({ top, right, bottom, left, width, height })
      })
    JS
  end

  def overlap?(one, other)
    one["left"] < other["right"] && other["left"] < one["right"] && one["top"] < other["bottom"] && other["top"] < one["bottom"]
  end
end
