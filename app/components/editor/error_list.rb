# frozen_string_literal: true

# The messages of a rejected derivation or save, e.g. the text pairs that miss the contrast bar.
class Components::Editor::ErrorList < Components::Base
  # From `md` up the list caps its own height and scrolls: the open group panel starts below it and reserves a fixed height for what
  # sits above (`GroupDialog::PANEL`). It is focusable, so the keyboard can scroll it.
  LIST = "list-disc space-y-1 rounded-md pl-5 text-sm text-destructive md:max-h-20 md:overflow-y-auto " \
         "focus-visible:ring-[3px] focus-visible:ring-ring/50 focus-visible:outline-none"
  private_constant :LIST

  def initialize(messages:)
    @messages = messages
  end

  def view_template
    return if @messages.empty?

    ul(class: LIST, tabindex: 0, aria: { label: "Errors" }, data: { testid: "editor-error-list" }) do
      @messages.each { |message| li { message } }
    end
  end
end
