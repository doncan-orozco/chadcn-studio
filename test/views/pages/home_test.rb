require "test_helper"

class Views::Pages::HomeTest < ActiveSupport::TestCase
  BASE = "https://studio.test".freeze

  test "a studio that cannot generate puts one muted line right under Create theme and no way to describe" do
    page = render_home(configured: false)

    assert_equal "Create theme", page.at_css("a[href='/themes/new']").text.strip
    note = page.at_css("a[href='/themes/new']").parent.next_element

    assert_equal "setup-note", note["data-testid"]
    assert_includes note["class"].split, "text-muted-foreground"
    assert_equal "Describing a theme is not set up in this studio.", note.text.strip
    assert_nil page.at_css("#generation-prompt, [data-testid=generate]")
    assert_empty page.css("a").select { |link| link.text.strip == "Describe a theme" }
  end

  test "a studio that can generate offers Describe a theme and says nothing about setup" do
    page = render_home(configured: true)

    assert_empty page.css("[data-testid=setup-note]")
    assert_equal 1, page.css("a").count { |link| link.text.strip == "Describe a theme" }
  end

  test "a fresh theme's row link opts out of prefetch, so the opening reaches the server" do
    fresh = themes(:slate)
    page = render_home(themes: Theme.all, fresh_ids: [ fresh.id ])

    assert_equal "false", page.at_css("a[href='#{edit_path(fresh)}']")["data-turbo-prefetch"]
  end

  test "a theme that is not fresh keeps the default prefetch" do
    fresh = themes(:slate)
    seen = themes(:zinc)
    page = render_home(themes: Theme.all, fresh_ids: [ fresh.id ])

    assert page.at_css("a[href='#{edit_path(seen)}']")
    assert_nil page.at_css("a[href='#{edit_path(seen)}']")["data-turbo-prefetch"]
  end

  test "the line under Your themes says what Export is for: download, add to your app or share" do
    page = render_home(themes: Theme.all)

    line_under_heading = page.css("h2").find { |heading| heading.text.strip == "Your themes" }.next_element

    assert_equal "p", line_under_heading.name
    assert_equal "Open a theme to edit or rename it. Use Export to download it, add it to your app or share it with a link.", line_under_heading.text.strip
  end

  test "each row's Delete is a ghost button, so it is not the loudest control of the row" do
    page = render_home(themes: Theme.all)

    triggers = page.css("ul[aria-label='Your themes'] [data-slot=alert-dialog-trigger]")

    assert_equal Theme.count, triggers.size
    assert_equal [ "ghost" ], triggers.map { |trigger| trigger["data-variant"] }.uniq
  end

  test "each theme's row link has its own DOM id, the target of a publication's stream" do
    page = render_home(themes: Theme.all)

    ids = page.css("ul[aria-label='Your themes'] a[id]").map { |link| link["id"] }

    assert_equal Theme.all.map { |theme| Components::Themes::Row.dom_id(theme.id) }.sort, ids.sort
  end

  private

  def edit_path(theme) = Rails.application.routes.url_helpers.edit_theme_path(theme)

  def render_home(configured: true, themes: Theme.none, fresh_ids: [])
    presenter = Themes::Presenter::List.new(themes, configured: configured, base_url: BASE, fresh_ids: fresh_ids)
    Nokogiri::HTML5.fragment(ApplicationController.render(Views::Pages::Home.new(presenter), layout: false))
  end
end
