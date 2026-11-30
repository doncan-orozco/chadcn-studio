# frozen_string_literal: true

# A deleted theme's undo token (Themes::Service::UndoToken) -> the theme again: its palette derived from the stored inputs
# through `Derive`, its name, its slug when still free and its published time. Nothing is saved unless the palette passes.
class Themes::Operation::Restore < Core::Operation
  SLUG_ATTEMPTS = 3
  private_constant :SLUG_ATTEMPTS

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

  # The unique index is the arbiter: a lost slug race takes the next free slug, a bounded number of times.
  def persist(theme, slug, attempt: 1)
    theme.slug = Themes::Service::UniqueSlug.call(slug)
    return Success(theme) if theme.save
    return persist(theme, slug, attempt: attempt + 1) if theme.errors.of_kind?(:slug, :taken) && attempt < SLUG_ATTEMPTS

    Failure(model: theme, errors: model_errors(theme), code: :invalid)
  rescue ActiveRecord::RecordNotUnique
    raise if attempt >= SLUG_ATTEMPTS

    persist(theme, slug, attempt: attempt + 1)
  end
end
