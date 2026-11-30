# frozen_string_literal: true

# A deleted theme's snapshot (Themes::Service::UndoToken) -> the theme again: its palette derived from the stored inputs
# through `Derive`, its name, its slug when still free and its published time. Nothing is saved unless the palette passes.
class Themes::Operation::Restore < Core::Operation
  def initialize(derive: Themes::Operation::Derive.new)
    @derive = derive
    super()
  end

  def call(snapshot:)
    fail_with_code!(:expired) if snapshot.blank?

    snapshot = snapshot.to_h.stringify_keys
    derivation = step derive(snapshot["inputs"])
    theme = Theme.new(name: snapshot["name"], slug: free_slug(snapshot["slug"]), published_at: snapshot["published_at"],
                      light: derivation[:palette].root, dark: derivation[:palette].dark, inputs: derivation[:inputs].deep_stringify_keys)
    theme.save or fail_with_model!(theme, code: :invalid)

    { model: theme }
  end

  private

  def derive(inputs)
    outcome = @derive.call(inputs: inputs.to_h)
    outcome.success? ? Success(outcome.value!) : Failure(code: :invalid, errors: outcome.failure[:errors])
  end

  def free_slug(slug)
    return slug unless Theme.exists?(slug: slug)

    suffix = (2..).find { |number| !Theme.exists?(slug: "#{slug}-#{number}") }
    "#{slug}-#{suffix}"
  end
end
