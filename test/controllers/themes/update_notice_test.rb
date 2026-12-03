require "test_helper"

class Themes::UpdateNoticeTest < ActionDispatch::IntegrationTest
  test "PATCH /themes/:id names a pinned variable in the toast" do
    theme = themes(:zinc)
    patch theme_path(theme), params: { theme: { inputs: { overrides: { light: { border: "#9ca3af" } } } } }

    assert_equal "Zinc saved: borders pinned (light mode)", flash[:notice]
  end

  test "PATCH /themes/:id names a changed input and an unpinned variable" do
    theme = themes(:zinc)
    patch theme_path(theme), params: { theme: { inputs: { overrides: { light: { border: "#9ca3af" } } } } }
    patch theme_path(theme), params: { theme: { inputs: { primary: "oklch(0.55 0.2 250)", overrides: { light: { border: "" } } } } }

    assert_equal "Zinc saved: brand color changed, borders unpinned (light mode)", flash[:notice]
  end

  test "the editor's status after a save says what was kept, and only on that visit" do
    theme = themes(:zinc)
    patch theme_path(theme), params: { theme: { inputs: { tint: "0.7" } } }
    follow_redirect!

    assert_select "[data-testid=saved] [data-testid=saved-detail]", text: ": backgrounds and cards tinted 70%"

    get edit_theme_path(theme)

    assert_select "[data-testid=saved]", text: "Saved"
    assert_select "[data-testid=saved-detail]", 0
  end

  test "a save that changed nothing reads only Saved" do
    theme = themes(:zinc)
    patch theme_path(theme), params: { theme: { name: theme.name } }
    follow_redirect!

    assert_select "[data-testid=saved]", text: "Saved"
    assert_select "[data-testid=saved-detail]", 0
  end
end
