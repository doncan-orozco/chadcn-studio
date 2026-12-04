# frozen_string_literal: true

class Components::Themes::DeleteButton < Components::Base
  include Phlex::Rails::Helpers::FormAuthenticityToken

  # Destructive text and hover tint; each one beats the button variant's own hover color, in light and dark.
  DESTRUCTIVE_TEXT = "text-destructive hover:text-destructive hover:bg-destructive/10 dark:hover:bg-destructive/20"

  # Trigger variant => its destructive classes. Outline adds the border (dark: beats the variant's dark:border-input); ghost has none.
  VARIANT_CLASSES = {
    "outline" => "#{DESTRUCTIVE_TEXT} border-destructive/50 dark:border-destructive/50",
    "ghost" => DESTRUCTIVE_TEXT
  }.freeze

  VARIABLE_COUNT = (Chadcn::Theme::REQUIRED + Chadcn::Theme::ROOT_ONLY).size

  # label names the theme ("Delete Sunset"): it is the trigger's accessible name, the dialog title and the confirm.
  # variant is the trigger's weight, "outline" or "ghost" (KeyError otherwise); the dialog's confirm is destructive in both.
  def initialize(theme_id:, label:, size: "default", variant: "outline", **attrs)
    @theme_id = theme_id
    @label = label
    @size = size
    @variant = variant.to_s
    @variant_classes = VARIANT_CLASSES.fetch(@variant)
    @attrs = attrs
  end

  def view_template
    # Hidden: it is submitted by id from the portaled confirm, and must not become a flex item beside the trigger.
    form(id: form_id, action: theme_path(@theme_id), method: "post", hidden: true) do
      input(type: "hidden", name: "_method", value: "delete")
      input(type: "hidden", name: "authenticity_token", value: form_authenticity_token)
    end
    render Chadcn::AlertDialog.new(id: dialog_id) do
      render Chadcn::AlertDialog::Trigger.new(as_child: trigger_button) { "Delete" }
      render Chadcn::AlertDialog::Content.new { confirmation }
    end
  end

  private

  def form_id = "delete-theme-#{@theme_id}-form"

  def dialog_id = "delete-theme-#{@theme_id}-dialog"

  def trigger_button = Chadcn::Button.new(variant: @variant, size: @size, **button_attrs)

  # The confirm lives in the portaled content, outside the form, so it submits it by id. It is a plain submit button, not
  # AlertDialog::Action: Action closes (and may unmount) the content inside the click, before the browser submits. The
  # redirect closes the dialog, and Turbo disables the button while the DELETE is in flight.
  def confirmation
    render Chadcn::AlertDialog::Header.new do
      render(Chadcn::AlertDialog::Title.new { "#{@label}?" })
      render(Chadcn::AlertDialog::Description.new { "Its #{VARIABLE_COUNT} variables go with it. You can undo it right after deleting." })
    end
    render Chadcn::AlertDialog::Footer.new do
      render(Chadcn::AlertDialog::Cancel.new { "Cancel" })
      render(Chadcn::Button.new(variant: "destructive", type: "submit", form: form_id, data: { testid: "confirm-delete" }) { @label })
    end
  end

  # Every attribute the caller passes reaches the button; the destructive look is prepended to its class and the label is set last in its aria.
  def button_attrs
    @attrs.merge(class: [ @variant_classes, @attrs[:class] ].compact.join(" "), aria: { **@attrs[:aria], label: @label })
  end
end
