require "application_system_test_case"

class BrandHexTest < ApplicationSystemTestCase
  setup do
    @theme = themes(:zinc)
    visit edit_theme_path(@theme)
  end

  test "typing a hex with or without # sets the brand color and the subtitle shows that hex" do
    fill_in "Hex", with: "0f766e"
    find_field("Hex").send_keys(:enter)

    assert_selector :testid, "brand-hex", text: "#0f766e"
    assert_field "Hex", with: "#0f766e"
    assert_selector :testid, "unsaved"
    assert_match(/\Aoklch\(0\.511 /, evaluate_script("document.querySelector('[data-testid=preview-root]').style.getPropertyValue('--primary')").strip) # the derived teal
  end

  test "a complete hex applies as it is typed, with no Enter, and is derived once" do
    type_hex "#0f766e"

    assert_selector :testid, "brand-hex", text: "#0f766e"
    assert_selector :testid, "unsaved"
    assert_selector "#summary-brand", text: "Teal"
    assert_match(/\Aoklch\(0\.511 /, preview_primary)
    assert_equal "brand-hex", evaluate_script("document.activeElement.id")
    assert_equal 1, derivation_requests.size, "the three digits typed on the way are not a color yet"
  end

  test "six digits without # apply without rewriting the field under the caret" do
    type_hex "0f766e"

    assert_selector :testid, "brand-hex", text: "#0f766e"
    assert_field "Hex", with: "0f766e"
  end

  test "a partial hex waits: no error, no request, nothing unsaved" do
    before = find(:testid, "brand-hex").text
    type_hex "#0f76"

    assert_no_selector :testid, "brand-hex-error"
    assert_no_selector :testid, "unsaved"
    assert_field "Hex", with: "#0f76"
    assert_equal before, find(:testid, "brand-hex").text
    assert_empty derivation_requests

    find_field("Hex").send_keys("6", "e")

    assert_selector :testid, "brand-hex", text: "#0f766e"
    assert_equal 1, derivation_requests.size
  end

  test "Enter or leaving the field after the color applied does not derive it again" do
    type_hex "0f766e"

    assert_selector :testid, "brand-hex", text: "#0f766e"
    find_field("Hex").send_keys(:enter, :tab)

    assert_field "Hex", with: "#0f766e"

    type_hex "#123456" # a request Enter or Tab had sent would be logged before this one's swatch shows

    assert_selector :testid, "brand-hex", text: "#123456"
    assert_equal 2, derivation_requests.size
  end

  test "coming back to the editor, the picker and the Hex field still hold the color applied" do
    type_hex "#0f766e"

    assert_selector :testid, "brand-hex", text: "#0f766e"
    leave_and_come_back

    assert_field "Hex", with: "#0f766e"
    assert_field "Pick a color", with: "#0f766e"
    assert evaluate_script("window.sameDocument"), "a Turbo restoration, not a full load"
  end

  test "Enter on the untouched Hex field of a saved theme changes nothing" do
    find_field("Hex").send_keys(:enter)

    assert_no_selector :testid, "unsaved"

    type_hex "#123456" # a request Enter had sent would be logged before this one's swatch shows

    assert_selector :testid, "brand-hex", text: "#123456"
    assert_equal 1, derivation_requests.size
  end

  test "back on a restored editor, Enter sends the color shown again" do
    type_hex "#0f766e"

    assert_selector :testid, "brand-hex", text: "#0f766e"
    leave_and_come_back
    sent = derivation_requests.size
    find_field("Hex").send_keys(:enter)
    type_hex "#123456"

    assert_selector :testid, "brand-hex", text: "#123456"
    assert_equal sent + 2, derivation_requests.size
    assert evaluate_script("window.sameDocument"), "a Turbo restoration, not a full load"
  end

  test "a color whose derivation was cut off by leaving the editor applies on Enter after coming back" do
    held = hold_first_derivation
    type_hex "#0f766e"

    assert_selector :testid, "unsaved"
    assert held.pop(timeout: 10), "the derivation is in flight"
    leave_and_come_back

    assert_field "Hex", with: "#0f766e"
    assert_equal 1, derivation_requests.size, "taking the focused field away with the page sends nothing"
    assert_no_selector :testid, "brand-hex", text: "#0f766e"

    find_field("Hex").send_keys(:enter)

    assert_selector :testid, "brand-hex", text: "#0f766e"
    assert_match(/\Aoklch\(0\.511 /, preview_primary)
  end

  test "a color whose derivation was rejected applies on Enter once the cause is gone" do
    radius = "document.querySelector('input[name=\"theme[inputs][radius]\"]')"
    valid = evaluate_script("#{radius}.value")
    execute_script("#{radius}.value = 'wide'")
    type_hex "#0f766e"

    assert_selector :testid, "editor-errors", text: /radius/i
    assert_no_selector :testid, "brand-hex", text: "#0f766e"

    execute_script("#{radius}.value = arguments[0]", valid)
    find_field("Hex").send_keys(:enter)

    assert_selector :testid, "brand-hex", text: "#0f766e"
  end

  test "the error of a refused value goes away as soon as it is edited" do
    type_hex "teal"
    find_field("Hex").send_keys(:enter)

    assert_selector :testid, "brand-hex-error"

    find_field("Hex").send_keys(:backspace)

    assert_no_selector :testid, "brand-hex-error"
    assert_equal "false", find_field("Hex")["aria-invalid"]
  end

  test "the hex typed survives Save and is shown back" do
    type_hex "#0f766e"

    assert_selector :testid, "brand-hex", text: "#0f766e"
    click_on "Save theme"

    assert_text "Zinc saved"
    assert_selector :testid, "brand-hex", text: "#0f766e"
    assert_equal "#0f766e", @theme.reload.inputs["primary_hex"]
  end

  test "a three-digit hex is understood and spelled out in full" do
    fill_in "Hex", with: "#0fa"
    find_field("Hex").send_keys(:enter)

    assert_field "Hex", with: "#00ffaa"
  end

  test "moving a slider updates the Hex field to the same hex the subtitle shows" do
    before = find_field("Hex").value
    find("#primary-lightness [role=slider]").send_keys(:right, :right, :right)

    assert_no_field "Hex", with: before
    assert_field "Hex", with: find(:testid, "brand-hex").text.strip
  end

  test "after Enter in the Hex field the focus stays on it" do
    fill_in "Hex", with: "#0f766e"
    find_field("Hex").send_keys(:enter)

    assert_selector :testid, "brand-hex", text: "#0f766e"
    assert_equal "brand-hex", evaluate_script("document.activeElement.id")
  end

  test "something that is not a hex is refused where it was typed and changes nothing" do
    before = find(:testid, "brand-hex").text
    fill_in "Hex", with: "teal"
    find_field("Hex").send_keys(:enter)

    assert_selector :testid, "brand-hex-error", text: "Use a hex color"
    assert_equal "true", find_field("Hex")["aria-invalid"]
    assert_equal before, find(:testid, "brand-hex").text
  end

  private

  # Key by key, as a person types it, over whatever the field held.
  def type_hex(text)
    field = find_field("Hex")
    field.execute_script("this.select()")
    field.send_keys(*text.chars)
  end

  def leave_and_come_back
    execute_script("window.sameDocument = true; Turbo.visit(arguments[0])", root_path)

    assert_no_field "Hex"

    page.go_back
  end

  # The first request to /derivations is paused and never answered; the queue receives it once the browser has sent it.
  def hold_first_derivation
    held = Thread::Queue.new
    browser = page.driver.browser
    browser.network.intercept(pattern: "*/derivations*")
    first = true
    browser.on(:request) do |request|
      next request.continue unless first

      first = false
      held << request
    end
    held
  end

  def preview_primary = evaluate_script("arguments[0].style.getPropertyValue('--primary')", find(:testid, "preview-root")).strip

  def derivation_requests
    page.driver.browser.network.traffic.select { |exchange| exchange.request&.url&.include?("/derivations") }
  end
end
