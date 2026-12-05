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
  # Where `chadcn:theme:import` writes the theme in an app, so where a downloaded file belongs.
  def theme_file = "app/assets/tailwind/theme/theme.css"
  # Leads into the file's command (the command itself is its own block, so the user copies it rather than retyping it).
  def run_lead = "In your app's folder, run:"
  def file_import_command = rails_import(placeholder_path)
  # Inside the quotes the shell does not expand `~`, and the import reads the path as given, so the note asks for a real path.
  # The import rewrites only the colors block of the app's theme file and validates first, so nobody saves the download over
  # that file and drops the rest.
  def path_note = "Replace #{placeholder_path} with the file's full path, or its path from your app's folder; ~ is not expanded inside the quotes. " \
                  "The command replaces the colors in #{theme_file} and keeps the rest."
  # Only a published theme has a URL to import from.
  def import_alternative = published? ? "Or skip the file: run the import command below in your app's folder." : nil
  def import_command = rails_import(url)

  private

  # The stand-in the user replaces; the command and the note name the same one.
  def placeholder_path = "path/to/#{filename}"

  # Quoted because zsh reads unquoted square brackets as a file pattern.
  def rails_import(source) = %(bin/rails "theme:import[#{source}]")

  # One line without comment delimiters, so a theme name cannot close the comment and inject CSS.
  def comment_text = "chadcn-studio #{name} #{url}".gsub(/\s+/, " ").gsub("*/", "* /").gsub("/*", "/ *").strip[0, 200]
end
