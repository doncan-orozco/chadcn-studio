require "test_helper"

class ApplicationControllerTest < ActionDispatch::IntegrationTest
  setup { GenerateThemeJob.client = FakeGenerationClient.new }
  teardown { GenerateThemeJob.client = nil }

  test "every page view ends the landing, so the next opening of the editor clears New" do
    theme = land_a_generation
    get root_path
    get edit_theme_path(theme)
    get themes_path

    assert_select "[data-testid=new-badge]", count: 0
  end

  test "a prefetch keeps the landing, so the editor's first open after it stays New" do
    theme = land_a_generation
    get root_path, headers: { "X-Sec-Purpose" => "prefetch" }
    get edit_theme_path(theme)
    get themes_path

    assert_select "[data-testid=new-badge]", count: 1
  end

  private

  def land_a_generation
    post generations_path, params: { generation: { prompt: "warm sunset" } }
    follow_redirect!
    Theme.find_by!(name: "warm sunset")
  end
end
