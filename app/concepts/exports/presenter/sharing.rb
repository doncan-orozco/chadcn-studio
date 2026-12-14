# frozen_string_literal: true

# What the editor shows to publish a theme and take it out: the toggle's label and target, the download links and the
# command that imports the public URL.
class Exports::Presenter::Sharing < Core::Presenter::Base
  def initialize(theme, base_url:)
    super(theme)
    @base_url = base_url
  end

  def publication_path = helpers.theme_publication_path(__getobj__)
  def publication_label = published? ? "Unpublish" : "Publish"
  def unpublish? = published?
  def publication_state = published? ? "Published" : "Not published"
  def public_path = published? ? css.path : nil
  def dialog_title = "Export #{name}"
  # The dialog's one-sentence intro names the route to the import command first: Publish on a draft, Copy once the command is there.
  def dialog_description
    return "Copy the command that imports it into your app, or download theme.css to import the file." if published?

    "Publish to get the command that imports it into your app, or download theme.css to import the file."
  end

  def css = @css ||= Exports::Presenter::Css.new(__getobj__, base_url: @base_url)
  def json = @json ||= Exports::Presenter::Json.new(__getobj__)
end
