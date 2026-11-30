# frozen_string_literal: true

# A deleted theme's undo token (Themes::Service::UndoToken) -> the theme again: its palette derived from the stored inputs
# through `Derive`, its name, its slug when still free and its published time. Nothing is saved unless the palette passes.
class Themes::Operation::Restore < Core::Operation
  def initialize(derive: Themes::Operation::Derive.new)
    @derive = derive
    super()
  end

  def call(token:)
    snapshot = Themes::Service::UndoToken.read(token)
    fail_with_code!(:expired) if snapshot.blank?

    snapshot = snapshot.to_h.stringify_keys
    derivation = step derive(snapshot["inputs"])
    theme = Theme.new(name: snapshot["name"], published_at: snapshot["published_at"],
                      light: derivation[:palette].root, dark: derivation[:palette].dark, inputs: derivation[:inputs].deep_stringify_keys)
    step persist(theme, snapshot["slug"])

    { model: theme }
  end

  private

  def derive(inputs)
    outcome = @derive.call(inputs: inputs.to_h)
    outcome.success? ? Success(outcome.value!) : Failure(code: outcome.failure[:code], errors: outcome.failure[:errors])
  end

  def persist(theme, slug)
    return Success(theme) if Themes::Service::SlugPersister.call(theme, slug)

    Failure(model: theme, errors: model_errors(theme), code: :invalid)
  end
end
