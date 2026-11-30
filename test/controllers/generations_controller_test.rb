require "test_helper"

class GenerationsControllerTest < ActionDispatch::IntegrationTest
  include ActiveJob::TestHelper

  setup { GenerateThemeJob.client = FakeGenerationClient.new }
  teardown { GenerateThemeJob.client = nil }

  test "POST creates a theme, enqueues the job and opens the editor" do
    assert_enqueued_with(job: GenerateThemeJob) do
      assert_difference -> { Theme.count } => 1 do
        post generations_path, params: { generation: { prompt: "warm sunset" } }
      end
    end

    theme = Theme.find_by!(name: "warm sunset")

    assert_redirected_to edit_theme_path(theme)
    assert_equal "warm sunset", theme.generations.first.prompt
  end

  test "the editor opens with a toast naming the new theme, and its card says New until the editor is opened after the list" do
    post generations_path, params: { generation: { prompt: "warm sunset" } }
    theme = Theme.find_by!(name: "warm sunset")

    follow_redirect!

    assert_equal "Created warm sunset from your description", flash[:notice]

    get edit_theme_path(theme)
    get themes_path

    assert_select "[data-testid=theme-card]:has(a[href=?]) [data-testid=new-badge]", edit_theme_path(theme), text: "New"

    get edit_theme_path(theme), headers: { "X-Sec-Purpose" => "prefetch" }
    get themes_path

    assert_select "[data-testid=new-badge]", count: 1

    get edit_theme_path(theme)
    get themes_path

    assert_select "[data-testid=new-badge]", count: 0
  end

  test "a fresh card's edit link opts out of prefetch" do
    post generations_path, params: { generation: { prompt: "warm sunset" } }
    theme = Theme.find_by!(name: "warm sunset")

    get themes_path

    assert_select "a[href=?][data-turbo-prefetch=false]", edit_theme_path(theme)
  end

  test "every link to a fresh theme's editor opts out of prefetch" do
    post generations_path, params: { generation: { prompt: "warm sunset" } }
    theme = Theme.find_by!(name: "warm sunset")

    [ root_path, theme_path(theme) ].each do |path|
      get path

      assert_select "a[href=?][data-turbo-prefetch=false]", edit_theme_path(theme)
    end
  end

  test "leaving the landing for home and opening the editor counts as the first open" do
    post generations_path, params: { generation: { prompt: "warm sunset" } }
    theme = Theme.find_by!(name: "warm sunset")
    follow_redirect!

    get root_path
    get edit_theme_path(theme)
    get themes_path

    assert_select "[data-testid=new-badge]", count: 0
  end

  test "the editor's own form posts do not end the landing" do
    post generations_path, params: { generation: { prompt: "warm sunset" } }
    theme = Theme.find_by!(name: "warm sunset")
    follow_redirect!

    post derivations_path, params: { theme: { inputs: { primary: "#336699" } } }, as: :turbo_stream
    get edit_theme_path(theme)
    get themes_path

    assert_select "[data-testid=new-badge]", count: 1
  end

  test "a prefetch of the list during the landing does not end it" do
    post generations_path, params: { generation: { prompt: "warm sunset" } }
    theme = Theme.find_by!(name: "warm sunset")
    follow_redirect!

    get themes_path, headers: { "X-Sec-Purpose" => "prefetch" }
    get edit_theme_path(theme)
    get themes_path

    assert_select "[data-testid=new-badge]", count: 1
  end

  test "leaving the landing for the theme's page and opening the editor counts as the first open" do
    post generations_path, params: { generation: { prompt: "warm sunset" } }
    theme = Theme.find_by!(name: "warm sunset")
    follow_redirect!

    get theme_path(theme)
    get edit_theme_path(theme)
    get themes_path

    assert_select "[data-testid=new-badge]", count: 0
  end

  test "a blank prompt re-renders New theme with a readable message and creates nothing" do
    assert_no_enqueued_jobs do
      assert_no_difference -> { Theme.count } do
        post generations_path, params: { generation: { prompt: " " } }
      end
    end

    assert_response :unprocessable_entity
    assert_select "[data-testid=generation-status]", text: /1 to 2000/
    assert_select "[data-testid=new-theme-form]"
  end

  test "a prompt that cannot start keeps what was typed" do
    original = Rails.configuration.x.generations.hourly_cap
    Rails.configuration.x.generations.hourly_cap = 1
    post generations_path, params: { generation: { prompt: "calm blue" } }

    assert_response :unprocessable_entity
    assert_select "[data-testid=generation-status]", text: /hourly generation limit/
    assert_select "input#generation-prompt[value=?]", "calm blue"
  ensure
    Rails.configuration.x.generations.hourly_cap = original
  end

  test "the sixth request in a minute is throttled and creates nothing" do
    memory = ActiveSupport::Cache::MemoryStore.new
    Rails.cache.define_singleton_method(:increment) { |key, amount = 1, **options| memory.increment(key, amount, **options) }
    5.times { post generations_path, params: { generation: { prompt: "x" } } }

    assert_no_difference -> { Theme.count } do
      post generations_path, params: { generation: { prompt: "y" } }
    end
    assert_response :too_many_requests
    assert_select "[data-testid=generation-status]", text: /Too many generations/
  ensure
    Rails.cache.singleton_class.remove_method(:increment)
  end

  test "an unconfigured studio refuses a crafted POST and creates nothing" do
    GenerateThemeJob.client = nil
    key = ENV.delete("ANTHROPIC_API_KEY")

    assert_no_difference -> { Theme.count } do
      post generations_path, params: { generation: { prompt: "calm blue" } }
    end
    assert_response :unprocessable_entity
    assert_select "h1 + [data-testid=setup-note]", text: /ANTHROPIC_API_KEY/
  ensure
    ENV["ANTHROPIC_API_KEY"] = key if key
  end
end
