require "application_system_test_case"

class ExportsTest < ApplicationSystemTestCase
  test "a draft downloads right away, publishing adds the import command" do
    visit edit_theme_path(themes(:zinc))

    click_on "Export"

    assert_selector :testid, "export-draft"
    assert_selector :testid, "download-css"
    assert_selector :testid, "download-json"
    assert_no_selector :testid, "import-command"
    send_keys :escape

    assert_selector :testid, "publication-state", text: "Not published"
    click_on "Publish"

    assert_text "Theme published"
    assert_selector :testid, "publication-state", text: "Published"
    assert_selector :testid, "publication-link"
    assert_selector :testid, "publish-toggle", text: "Unpublish"

    click_on "Export"

    assert_selector :testid, "download-css"
    assert_selector :testid, "download-json"
    assert_match(%r{\Abin/rails "theme:import\[http://.+/t/zinc\.css\]"\z}, find(:testid, "import-command").text)
  end

  test "a published theme unpublishes from inside the dialog and the dialog stays open on its draft body" do
    visit edit_theme_path(themes(:slate))

    click_on "Export"

    assert_selector :testid, "dialog-published", text: "Published"
    find(:testid, "export-unpublish").click

    assert_selector :testid, "export-panel"
    assert_selector :testid, "export-stopped", text: "Slate is no longer shared. Its public link has stopped working."
    assert_selector :testid, "download-css"
    assert_no_selector :testid, "import-command"
    assert_not_predicate themes(:slate).reload, :published?
    send_keys :escape

    assert_selector :testid, "publication-state", text: "Not published"
  end

  test "home unpublishes a theme from its row and the dialog stays open on its draft body" do
    visit root_path

    find("button[aria-label='Export #{themes(:slate).name}']").click
    find(:testid, "export-unpublish").click

    assert_current_path root_path
    assert_selector :testid, "export-panel"
    assert_selector :testid, "export-stopped", text: "Slate is no longer shared. Its public link has stopped working."
    assert_selector :testid, "download-css"
    assert_no_selector :testid, "import-command"
    assert_not_predicate themes(:slate).reload, :published?
    send_keys :escape

    assert_selector "button[aria-label='Export #{themes(:slate).name}']", count: 1
  end

  test "a draft publishes from inside the dialog and the dialog stays open" do
    visit edit_theme_path(themes(:zinc))

    click_on "Export"
    click_on "Publish and show import command"

    assert_selector :testid, "export-panel"
    assert_selector :testid, "download-css"
    assert_match(%r{\Abin/rails "theme:import\[http://.+/t/zinc\.css\]"\z}, find(:testid, "import-command").text)
    assert_predicate themes(:zinc).reload, :published?
    assert_selector :testid, "publication-state", text: "Published"
    assert_selector :testid, "publication-link", text: %r{/t/zinc\.css}
    send_keys :escape

    assert_no_selector :testid, "export-panel"
    assert_selector :testid, "publish-toggle", text: "Unpublish"

    click_on "Export"

    assert_selector :testid, "download-css"
    assert_no_selector :testid, "export-draft"
  end

  test "the import command shows in full and a Copy button confirms the copy" do
    visit edit_theme_path(themes(:slate))

    click_on "Export"
    command = find(:testid, "import-command")

    assert_match(%r{\Abin/rails "theme:import\[http://.+/t/slate\.css\]"\z}, command.text)
    assert_operator command.native.property("scrollWidth"), :<=, command.native.property("clientWidth")
    click_on "Copy command"

    assert_selector :testid, "import-copy", text: "Copied"
    assert_selector :testid, "import-copy-status", text: "Copied", visible: :all
    assert_selector :testid, "import-copy", text: "Copy command", exact_text: true, wait: 5
  end

  test "the public link has its own Copy, which confirms without touching the command's" do
    visit edit_theme_path(themes(:slate))

    click_on "Export"

    assert_match(%r{\Ahttp://.+/t/slate\.css\z}, find(:testid, "public-link").text)
    click_on "Copy link"

    assert_selector :testid, "public-link-copy", text: "Copied"
    assert_selector :testid, "public-link-copy-status", text: "Copied", visible: :all
    # Read once: a retrying wait would outlast the controller's 2 s reset and hide a wrong confirmation of the command.
    assert_selector :testid, "import-copy", text: "Copy command", exact_text: true, wait: 0
    assert_selector :testid, "import-copy-status", text: "", exact_text: true, visible: :all, wait: 0
    assert_selector :testid, "public-link-copy", text: "Copy link", exact_text: true, wait: 5
  end

  test "the CSS download is labelled and saved as theme.css, and the dialog says it was downloaded" do
    visit edit_theme_path(themes(:slate))

    click_on "Export"
    link = find(:testid, "download-css")

    assert_equal "Download theme.css", link.text
    assert_equal "theme.css", link[:download]
    assert_no_selector :testid, "download-css-status", text: "Downloaded", visible: :all
    assert_no_selector :testid, "download-next"
    link.click

    assert_selector :testid, "download-next", text: "Replace path/to/theme.css"
    assert_selector :testid, "download-css-status", text: "Downloaded theme.css"
    find(:testid, "file-command-copy").click

    assert_selector :testid, "file-command-copy", text: "Copied"
    assert_selector :testid, "file-command-copy", text: "Copy command", exact_text: true, wait: 5
    assert_selector :testid, "download-css-status", text: "Downloaded theme.css"
  end

  test "the download line goes away when the dialog closes" do
    visit edit_theme_path(themes(:slate))

    click_on "Export"
    find(:testid, "download-css").click

    assert_selector :testid, "download-css-status", text: "Downloaded theme.css"
    send_keys :escape

    assert_no_selector :testid, "export-panel"
    click_on "Export"

    assert_selector :testid, "download-css"
    assert_no_selector :testid, "download-css-status", text: "Downloaded", visible: :all
    assert_no_selector :testid, "download-next"
  end

  test "unpublishing takes the theme off its URL" do
    visit edit_theme_path(themes(:slate))

    click_on "Unpublish"

    assert_text "Theme unpublished"
    assert_selector :testid, "publication-state", text: "Not published"
    click_on "Export"

    assert_selector :testid, "export-draft"
  end

  test "home exports a published theme from its row without opening the editor" do
    visit root_path

    find("button[aria-label='Export Slate']").click
    find(:testid, "download-css").click

    assert_current_path root_path
    assert_selector :testid, "download-css-status", text: "Downloaded theme.css"
    assert_selector :testid, "file-command", text: %(bin/rails "theme:import[path/to/theme.css]")
    assert_no_selector :testid, "import-command"
  end

  test "home's row follows publishing and unpublishing in its dialog" do
    visit root_path
    row = "##{Components::Themes::Row.dom_id(themes(:zinc).id)}"

    within(row) { assert_no_selector :testid, "row-published" }
    find("button[aria-label='Export Zinc']").click
    click_on "Publish and show import command"

    assert_selector :testid, "dialog-published"
    send_keys :escape

    assert_no_selector :testid, "export-panel"
    within(row) { assert_selector :testid, "row-published", text: "Published" }
    find("button[aria-label='Export Zinc']").click
    find(:testid, "export-unpublish").click

    assert_selector :testid, "export-stopped", text: "Zinc is no longer shared. Its public link has stopped working."
    send_keys :escape

    within(row) { assert_no_selector :testid, "row-published" }
  end

  test "the themes list exports from a card, and a draft publishes from the card's dialog" do
    visit themes_path

    find("button[aria-label='Export Zinc']").click

    assert_selector :testid, "export-draft"
    click_on "Publish and show import command"

    assert_current_path themes_path
    assert_selector :testid, "download-css"
    assert_selector "button[aria-label='Export Zinc']", count: 1
    assert_match(%r{/t/zinc\.css\]"\z}, find(:testid, "import-command").text)
    assert_predicate themes(:zinc).reload, :published?
  end

  test "a draft's download shows the file's command with a Copy of its own" do
    visit edit_theme_path(themes(:zinc))

    click_on "Export"

    assert_no_selector :testid, "file-command"
    find(:testid, "download-css").click

    assert_selector :testid, "file-command", text: %(bin/rails "theme:import[path/to/theme.css]")
    click_on "Copy command"

    assert_selector :testid, "file-command-copy", text: "Copied"
    assert_selector :testid, "file-command-copy-status", text: "Copied", visible: :all
    assert_selector :testid, "file-command-copy", text: "Copy command", exact_text: true, wait: 5
  end

  test "on a published theme the file's Copy confirms only its own button" do
    visit edit_theme_path(themes(:slate))
    click_on "Export"
    find(:testid, "download-css").click

    # The published command sits behind "Or skip the file" after a download: opened first, so both buttons are on screen.
    find(:testid, "download-next").find("summary", text: "Or skip the file").click
    find(:testid, "file-command-copy").click

    assert_selector :testid, "file-command-copy", text: "Copied"
    assert_selector :testid, "file-command-copy-status", text: "Copied", visible: :all
    # #confirm sets the button and the status in one tick and restores both after 2 s; a retrying wait would outlast
    # that restore and hide a wrong confirmation of the published command, so these checks read the state once.
    assert_selector :testid, "import-copy", text: "Copy command", exact_text: true, wait: 0
    assert_selector :testid, "import-copy-status", text: "", exact_text: true, visible: :all, wait: 0
  end

  test "on a draft the fill moves from Publish to the file command's Copy, and is back on reopening" do
    visit edit_theme_path(themes(:zinc))
    click_on "Export"
    primary = token_background("bg-primary")

    # Colours transition, so a button's computed look is awaited in an `assert_selector` filter block, which retries until it
    # matches. A clicked button keeps the pointer, and its hover fill also differs from primary, so the pointer is moved off
    # first and a button has to settle on the whole look of the outline sibling that was never hovered.
    assert_selector(:testid, "export-publish") { |button| background_of(button) == primary }
    assert_selector(:testid, "download-css") { |button| background_of(button) != primary }

    find(:testid, "download-css").click
    find(:testid, "file-command").hover

    assert_selector(:testid, "file-command-copy") { |button| background_of(button) == primary }
    assert_looks_outline "export-publish"
    assert_looks_outline "download-css"
    send_keys :escape

    assert_no_selector :testid, "export-panel"
    click_on "Export"

    assert_selector(:testid, "export-publish") { |button| background_of(button) == primary }
  end

  test "in dark mode a draft's Publish settles on the dark outline look once the file's command shows" do
    visit edit_theme_path(themes(:zinc))
    choose_appearance "dark"

    assert_selector "html.dark"

    click_on "Export"
    primary = token_background("bg-primary")

    assert_selector(:testid, "export-publish") { |button| background_of(button) == primary }

    find(:testid, "download-css").click
    find(:testid, "file-command").hover

    assert_selector(:testid, "file-command-copy") { |button| background_of(button) == primary }
    assert_looks_outline "export-publish"
  end

  test "on a published theme a download leaves one command and one filled Copy, and the public link waits behind Or skip the file" do
    visit edit_theme_path(themes(:slate))
    click_on "Export"
    primary = token_background("bg-primary")

    assert_selector(:testid, "import-copy") { |button| background_of(button) == primary }

    find(:testid, "download-css").click
    find(:testid, "file-command").hover

    assert_no_selector :testid, "import-command"
    assert_no_selector :testid, "public-link"
    assert_selector :testid, "file-command-copy", count: 1
    assert_selector :button, "Copy command", count: 1
    assert_selector(:testid, "file-command-copy") { |button| background_of(button) == primary }
    assert_looks_outline "download-css"
    assert_selector(:testid, "download-json") { |button| background_of(button) != primary }

    find(:testid, "download-next").find("summary", text: "Or skip the file").click
    find(:testid, "file-command").hover

    assert_selector :testid, "import-command"
    assert_selector :testid, "public-link"
    assert_selector(:testid, "file-command-copy") { |button| background_of(button) == primary }
    assert_looks_outline "import-copy"
    send_keys :escape

    assert_no_selector :testid, "export-panel"
    click_on "Export"

    assert_selector :testid, "import-command"
    assert_selector(:testid, "import-copy") { |button| background_of(button) == primary }
  end

  test "on a published theme the keyboard opens Or skip the file and reaches the public link" do
    visit edit_theme_path(themes(:slate))
    click_on "Export"
    find(:testid, "download-css").click

    find(:testid, "file-command-copy").send_keys(:tab)

    assert_selector "summary", text: "Or skip the file", focused: true
    send_keys :enter

    assert_selector :testid, "public-link"
    send_keys :tab

    assert_selector :testid, "public-link-copy", focused: true
  end

  test "after a download the path note fits on one line" do
    visit edit_theme_path(themes(:slate))
    click_on "Export"
    find(:testid, "download-css").click
    note = find(:testid, "path-note")
    lines = note.evaluate_script("this.getBoundingClientRect().height / parseFloat(getComputedStyle(this).lineHeight)")

    assert_in_delta 1.0, lines, 0.1
  end

  test "a draft's dialog opens from the editor on the CSS download, so a stray Enter downloads and never publishes" do
    visit edit_theme_path(themes(:zinc))

    click_on "Export"

    assert_selector :testid, "download-css", focused: true
    send_keys :enter

    assert_selector :testid, "download-css-status", text: "Downloaded theme.css"
    assert_selector :testid, "export-draft"
    assert_no_selector :testid, "import-command"
    assert_not_predicate themes(:zinc).reload, :published?
  end

  test "a draft's dialog opens from a home row on the CSS download, so a stray Enter downloads and never publishes" do
    visit root_path

    find("button[aria-label='Export Zinc']").click

    assert_selector :testid, "download-css", focused: true
    send_keys :enter

    assert_selector :testid, "download-css-status", text: "Downloaded theme.css"
    assert_selector :testid, "export-draft"
    assert_no_selector :testid, "import-command"
    assert_not_predicate themes(:zinc).reload, :published?
  end

  test "a published theme's dialog opens on the import command's Copy" do
    visit edit_theme_path(themes(:slate))

    click_on "Export"

    assert_selector :testid, "import-copy", focused: true
  end

  test "publishing from inside the dialog reopens it on the import command's Copy" do
    visit edit_theme_path(themes(:zinc))
    click_on "Export"

    click_on "Publish and show import command"

    assert_selector :testid, "import-copy", focused: true
  end

  test "unpublishing from inside the dialog reopens it on the CSS download" do
    visit edit_theme_path(themes(:slate))
    click_on "Export"

    find(:testid, "export-unpublish").click

    assert_selector :testid, "export-draft"
    assert_selector :testid, "download-css", focused: true
  end

  private

  # Waits until the button looks like the CSS download's outline sibling, `download-json`.
  def assert_looks_outline(testid)
    outline = find(:testid, "download-json")

    assert_selector(:testid, testid) { |button| look_of(button) == look_of(outline) }
  end

  def background_of(element) = element.evaluate_script("getComputedStyle(this).backgroundColor")

  # Fill, text colour, border width and border colour, as computed.
  def look_of(element)
    element.evaluate_script(<<~JS)
      (({ backgroundColor, color, borderTopWidth, borderTopColor }) => [ backgroundColor, color, borderTopWidth, borderTopColor ])(getComputedStyle(this))
    JS
  end

  # The computed colour of a semantic token, read from a probe so the test never hard-codes a colour.
  def token_background(utility)
    evaluate_script(<<~JS)
      (() => { const probe = document.createElement("span"); probe.className = "#{utility}"; document.body.append(probe)
               const color = getComputedStyle(probe).backgroundColor; probe.remove(); return color })()
    JS
  end
end
