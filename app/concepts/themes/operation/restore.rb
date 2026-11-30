# frozen_string_literal: true

# A deleted theme's undo token (Themes::Service::UndoToken) -> its stored snapshot, claimed once -> the theme again: its palette derived from the stored inputs
# through `Derive`, its name, its slug when still free and its published time. Nothing is saved unless the palette passes.
class Themes::Operation::Restore < Core::Operation
  def initialize(derive: Themes::Operation::Derive.new, store: Rails.cache)
    @derive = derive
    @store = store
    super()
  end

  def call(token:)
    snapshot = claim(Themes::Service::UndoToken.read(token))
    fail_with_code!(:expired) if snapshot.blank?

    snapshot = snapshot.to_h.stringify_keys
    derivation = step derive(snapshot["inputs"])
    theme = Theme.new(name: snapshot["name"], published_at: snapshot["published_at"],
                      light: derivation[:palette].root, dark: derivation[:palette].dark, inputs: derivation[:inputs].deep_stringify_keys)
    step persist(theme, snapshot["slug"])

    { model: theme }
  end

  private

  # The first restore wins: the snapshot is read and its delete is the arbiter, so a replay or a second tab finds it gone.
  # Anything but a Hash in the store is no snapshot.
  def claim(key)
    return if key.blank?

    store_key = Themes::Service::UndoToken.store_key(key)
    snapshot = @store.read(store_key)
    snapshot if snapshot.is_a?(Hash) && @store.delete(store_key)
  end

  def derive(inputs)
    outcome = @derive.call(inputs: inputs.to_h)
    outcome.success? ? Success(outcome.value!) : Failure(code: outcome.failure[:code], errors: outcome.failure[:errors])
  end

  def persist(theme, slug)
    return Success(theme) if Themes::Service::SlugPersister.call(theme, slug)

    Failure(model: theme, errors: model_errors(theme), code: :invalid)
  end
end
