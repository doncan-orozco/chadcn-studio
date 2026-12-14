# frozen_string_literal: true

# A theme as the shadcn `theme.css` colors section: what ui.shadcn.com/themes produces and `chadcn:theme:import` consumes.
# The palette is re-validated by Exports::Service::Servable before this is built (theme-science R12).
class Exports::Presenter::Css < Core::Presenter::Base
  CONTENT_TYPE = "text/css"

  def initialize(theme, base_url:)
    super(theme)
    @base_url = base_url
  end

  def body
    [
      Chadcn::Theme::COLORS_START,
      "/* source: #{comment_text} */",
      Chadcn::Theme.render_colors(palette) + Chadcn::Theme::COLORS_END,
      ""
    ].join("\n")
  end

  def url = "#{@base_url}#{path}"
  # Names the URL shown on its own, and a Copy that says apart from the command's what it copies.
  def link_label = "Public link"
  def copy_link_label = "Copy link"
  def path = helpers.theme_export_path(slug, format: "css")
  # What the studio's download link points at: the public URL once published, the draft export before.
  def download_path = published? ? path : helpers.theme_export_path(slug, format: "css", draft: 1)
  # Always theme.css: the name `chadcn:theme:import` and shadcn use, whatever the theme is called.
  def filename = "theme.css"
  def download_label = "Download #{filename}"
  def downloaded_label = "Downloaded #{filename}"
  def content_type = CONTENT_TYPE
  # Leads into the file's command (the command itself is its own block, so the user copies it rather than retyping it).
  def run_lead = "In your app's folder, run:"
  def file_import_command = rails_import(placeholder_path)
  # One line under the command: inside the quotes the shell does not expand `~`, and the import reads the path as given.
  def path_note = "Replace #{placeholder_path} with the file's full path, without ~."
  # Only a published theme has a URL to import from, so only it can skip the file.
  def skip_label = published? ? "Or skip the file" : nil
  def skip_note = published? ? "Run the import command below in your app's folder; it reads the theme from its public link." : nil
  def import_command = rails_import(url)

  private

  # The stand-in the user replaces; the command and the note name the same one.
  def placeholder_path = "path/to/#{filename}"

  # Quoted because zsh reads unquoted square brackets as a file pattern.
  def rails_import(source) = %(bin/rails "theme:import[#{source}]")

  # One line without comment delimiters, so a theme name cannot close the comment and inject CSS.
  def comment_text = "chadcn-studio #{name} #{url}".gsub(/\s+/, " ").gsub("*/", "* /").gsub("/*", "/ *").strip[0, 200]
end
