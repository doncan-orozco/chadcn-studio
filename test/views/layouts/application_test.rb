require "test_helper"

class Views::Layouts::ApplicationTest < ActionDispatch::IntegrationTest
  test "the toaster gives its close button a class of its own, without an ::after overlay" do
    get edit_theme_path(themes(:slate))
    classes = JSON.parse(css_select("#toaster").first["data-chadcn--sonner-toast-options-value"]).dig("classNames", "closeButton")

    assert_predicate classes, :present?
    assert_no_match(/after:/, classes)
  end

  test "the deleted line and the undo token never reach the toaster" do
    delete theme_path(themes(:slate))
    follow_redirect!
    token = css_select("input[name=token]").first["value"]
    toaster = css_select("#toaster").first.to_s

    assert_predicate token, :present?
    assert_not_includes toaster, token
    assert_not_includes toaster, "deleted"
  end
end
