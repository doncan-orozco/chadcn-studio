require "test_helper"

class Themes::RestorationsControllerTest < ActionDispatch::IntegrationTest
  test "Undo restores the deleted theme" do
    sunset = Themes::Operation::Create.new.call(name: "Sunset", primary: "oklch(0.7 0.15 40)").value![:model]
    delete theme_path(sunset)
    follow_redirect!
    token = css_select("form[action='#{restorations_path}'] input[name=token]").first["value"]

    assert_difference("Theme.count", 1) { post restorations_path, params: { token: token } }
    assert_redirected_to themes_path
    assert_equal "Sunset restored", flash[:notice]
    assert_equal sunset.light, Theme.find_by!(slug: sunset.slug).light
  end

  test "Undo with an expired token restores nothing" do
    sunset = Themes::Operation::Create.new.call(name: "Sunset", primary: "oklch(0.7 0.15 40)").value![:model]
    token = Themes::Service::UndoToken.issue(sunset)
    sunset.destroy!

    travel(11.minutes) do
      assert_no_difference("Theme.count") { post restorations_path, params: { token: token } }
    end
    assert_redirected_to themes_path
    assert_equal "That theme could not be restored", flash[:alert]
  end

  test "a forged token restores nothing" do
    assert_no_difference("Theme.count") { post restorations_path, params: { token: "nope" } }

    assert_redirected_to themes_path
    assert_equal "That theme could not be restored", flash[:alert]
  end
end
