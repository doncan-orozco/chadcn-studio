require "test_helper"

class Themes::RestorationsControllerTest < ActionDispatch::IntegrationTest
  setup { @store = ActiveSupport::Cache::MemoryStore.new }

  test "Undo restores the deleted theme" do
    sunset = Themes::Operation::Create.new.call(name: "Sunset", primary: "oklch(0.7 0.15 40)").value![:model]
    token = delete_and_take_token(sunset)

    with_cache(@store) do
      assert_difference("Theme.count", 1) { post restorations_path, params: { token: token } }
    end
    assert_redirected_to themes_path
    assert_equal "Sunset restored", flash[:notice]
    assert_equal sunset.light, Theme.find_by!(slug: sunset.slug).light
  end

  test "a replayed token (a second tab) restores nothing" do
    sunset = Themes::Operation::Create.new.call(name: "Sunset", primary: "oklch(0.7 0.15 40)").value![:model]
    token = delete_and_take_token(sunset)

    with_cache(@store) do
      post restorations_path, params: { token: token }

      assert_no_difference("Theme.count") { post restorations_path, params: { token: token } }
    end
    assert_equal "That theme could not be restored", flash[:alert]
  end

  test "Undo with an expired token restores nothing" do
    sunset = Themes::Operation::Create.new.call(name: "Sunset", primary: "oklch(0.7 0.15 40)").value![:model]
    token = delete_and_take_token(sunset)

    travel(11.minutes) do
      with_cache(@store) { assert_no_difference("Theme.count") { post restorations_path, params: { token: token } } }
    end

    assert_redirected_to themes_path
    assert_equal "That theme could not be restored", flash[:alert]
  end

  test "a forged token restores nothing" do
    assert_no_difference("Theme.count") { post restorations_path, params: { token: "nope" } }

    assert_redirected_to themes_path
    assert_equal "That theme could not be restored", flash[:alert]
  end

  private

  def delete_and_take_token(theme)
    with_cache(@store) { delete theme_path(theme) }
    follow_redirect!
    css_select("form[action='#{restorations_path}'] input[name=token]").first["value"]
  end
end
