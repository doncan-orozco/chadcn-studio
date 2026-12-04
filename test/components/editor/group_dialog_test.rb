require "test_helper"

class Components::Editor::GroupDialogTest < ActiveSupport::TestCase
  Group = Struct.new(:key, :label, :description, :summary, :panel_id, :summary_id, :trigger_id, keyword_init: true)

  test "the entry shows the group's label and summary in its trigger" do
    html = render_dialog

    assert_includes html, "Dark mode"
    assert_includes html, ">System</span>"
    assert_includes html, 'id="summary-dark"'
  end

  test "every group row ends in a decorative chevron, so it reads as something that opens" do
    rows = Themes::Presenter::Group.all(themes(:zinc)).reject { |group| group.key == "brand" }

    rows.each do |group|
      trigger = Nokogiri::HTML5.fragment(render_dialog(group)).at_css("##{group.trigger_id}")
      last = trigger.element_children.last

      assert_equal "svg", last.name, group.key
      assert_includes last["class"].split, "lucide-chevron-right", group.key
      assert_equal "true", last["aria-hidden"], group.key
    end
  end

  test "the open brand group is not a row, so it gets no opening chevron" do
    html = render_dialog(Themes::Presenter::Group.new(themes(:zinc), key: "brand"))

    assert_nil Nokogiri::HTML5.fragment(html).at_css(".lucide-chevron-right")
  end

  test "read-only groups link to Advanced; brand, radius and advanced do not" do
    html = ->(key) { render_dialog(Themes::Presenter::Group.new(themes(:zinc), key: key)) }

    assert_includes html.("surfaces"), "For an exact color, such as a border, use Advanced"
    assert_includes html.("surfaces"), 'data-editor--panel-link-trigger-id-value="group-advanced-trigger"'
    %w[brand radius advanced].each { |key| refute_includes html.(key), "editor--panel-link", key }
  end

  test "Backgrounds offers Advanced above the tint slider, once" do
    html = render_dialog(Themes::Presenter::Group.new(themes(:zinc), key: "surfaces"))

    assert_operator html.index("Open Advanced"), :<, html.index("Neutral tint")
    assert_equal 1, html.scan("Open Advanced").size
  end

  test "the neutral tint slider says how much and toward what: live percent, Gray and Brand color ends, a hint" do
    doc = Nokogiri::HTML5.fragment(render_dialog(Themes::Presenter::Group.new(themes(:zinc), key: "surfaces")))

    assert_match(/\A\d+%\z/, doc.at_css("[data-testid=neutral-tint-value]").text)
    assert_equal [ "Gray", "Brand color" ], doc.css("[data-testid=neutral-tint-ends] span").map(&:text)
    assert_equal "neutral-tint-hint", doc.at_css("[data-controller=editor--slider-speech]")["data-editor--slider-speech-describedby-value"]
    assert_match(/\S/, doc.at_css("#neutral-tint-hint").text)
  end

  test "the tint slider's hint says how the light surfaces respond" do
    doc = Nokogiri::HTML5.fragment(render_dialog(Themes::Presenter::Group.new(themes(:zinc), key: "surfaces")))
    start = (Themes::Service::Harmony::SURFACE_TINT_START * 100).round

    assert_includes doc.at_css("#neutral-tint-hint").text, "In light mode, the page and cards stay white up to #{start}% and take the color above it."
  end

  test "the inline brand group tells what Save does after the live changes" do
    html = render_dialog(Themes::Presenter::Group.new(themes(:zinc), key: "brand"))

    assert_includes html, "Changes show live; Save keeps them."
  end

  test "the All brand colors summary looks like a disclosure: bordered row, turning chevron, focus ring, closed by default" do
    html = render_dialog(Themes::Presenter::Group.new(themes(:zinc), key: "brand"))
    summary = Nokogiri::HTML.fragment(html).at_css("summary")

    %w[border hover:bg-accent focus-visible:ring-[3px]].each { |token| assert_includes summary["class"].split, token }
    assert_includes summary.at_css("svg")["class"].split, "group-open:rotate-180"
    assert_nil Nokogiri::HTML.fragment(html).at_css("details")["open"]
  end

  test "the All brand colors summary says what it holds, in readable text" do
    html = render_dialog(Themes::Presenter::Group.new(themes(:zinc), key: "brand"))

    assert_equal "All brand colors (light and dark)", Nokogiri::HTML5.fragment(html).at_css("summary").text.strip
    assert_not_includes html, "Brand variables"
  end

  test "Radius shows the slider, the rem box and one readout, without read-only rows" do
    doc = Nokogiri::HTML5.fragment(render_dialog(Themes::Presenter::Group.new(themes(:zinc), key: "radius")))
    panel = Nokogiri::HTML5.fragment(doc.at_css("template").inner_html)

    assert panel.at_css("[data-testid=radius]")
    assert panel.at_css("[data-testid=radius-number]")
    assert_equal 1, panel.css("[data-testid=radius-value]").size
    assert panel.at_css("[data-testid=all-values-link]")
    assert_nil panel.at_css("[data-testid=variable-rows]")
    assert_nil panel.at_css("#rows-radius")
  end

  test "a group's dialog renders the rows stream target exactly when the group lists rows" do
    Themes::Presenter::Group.all(themes(:zinc)).each do |group|
      html = render_dialog(group)

      assert_equal group.lists_rows?, html.include?(%(id="#{group.rows_id}")), group.key
    end
  end

  test "the Advanced entry carries the trigger id the links name" do
    assert_includes render_dialog(Themes::Presenter::Group.new(themes(:zinc), key: "advanced")), 'id="group-advanced-trigger"'
  end

  test "the See all values link names the group it opens" do
    html = render_dialog(Themes::Presenter::Group.new(themes(:zinc), key: "surfaces"))

    assert_match(/<a [^>]*aria-label="See all values for Backgrounds, cards and text"[^>]*>See all values<\/a>/, html)
  end

  test "the panel is force-mounted in the portal's template, so a closed group keeps its fields" do
    template = Nokogiri::HTML5.fragment(render_dialog).at_css("template")

    assert Nokogiri::HTML5.fragment(template.inner_html).at_css("[data-testid=group-dark-panel]")
  end

  test "the popover's content may shrink its children, so nothing runs past its box" do
    assert_includes render_dialog, "[&>*]:min-w-0"
  end

  private

  def render_dialog(subject = group)
    dialog = Components::Editor::GroupDialog.new(group: subject)
    host = Class.new(Components::Base) { define_method(:view_template) { render(Chadcn::Sidebar::Provider.new { render dialog }) } }
    host.new.call
  end

  def group
    Group.new(key: "dark", label: "Dark mode", description: "Light, dark or system.", summary: "System", panel_id: "group-dark", summary_id: "summary-dark", trigger_id: "group-dark-trigger")
  end
end
