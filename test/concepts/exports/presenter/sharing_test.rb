require "test_helper"

class Exports::Presenter::SharingTest < ActiveSupport::TestCase
  def sharing(theme) = Exports::Presenter::Sharing.new(theme, base_url: "https://studio.test")

  test "a draft offers to publish" do
    assert_equal "Publish", sharing(themes(:zinc)).publication_label
    assert_not sharing(themes(:zinc)).unpublish?
  end

  test "a published theme offers to unpublish and exposes its export urls" do
    presenter = sharing(themes(:slate))

    assert_equal "Unpublish", presenter.publication_label
    assert_predicate presenter, :unpublish?
    assert_equal "/themes/#{themes(:slate).id}/publication", presenter.publication_path
    assert_equal "/t/slate.css", presenter.css.path
    assert_equal "/t/slate.json", presenter.json.path
    assert_equal %(bin/rails "theme:import[https://studio.test/t/slate.css]"), presenter.css.import_command
  end

  test "a draft's dialog description leads with Publish as the way to the import command" do
    assert_equal "Publish to get the command that imports it into your app, or download theme.css to import the file.", sharing(themes(:zinc)).dialog_description
  end

  test "a published theme's dialog description names Copy, since there is nothing left to publish" do
    assert_equal "Copy the command that imports it into your app, or download theme.css to import the file.", sharing(themes(:slate)).dialog_description
  end
end
