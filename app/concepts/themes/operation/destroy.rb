# frozen_string_literal: true

# Deletes a theme and, so the delete can be undone, keeps its snapshot in the store for UndoToken::EXPIRES_IN. The store
# never fails the delete: when it refuses the write there is no undo token, so no Undo is offered.
class Themes::Operation::Destroy < Core::Operation
  def initialize(store: Rails.cache)
    @store = store
    super()
  end

  def call(model:)
    snapshot = Themes::Service::UndoToken.snapshot(model)
    model.destroy or fail_with_model!(model, code: :not_destroyed)

    { model: model, undo_token: stash(snapshot) }
  end

  private

  def stash(snapshot)
    key = SecureRandom.uuid
    written = @store.write(Themes::Service::UndoToken.store_key(key), snapshot, expires_in: Themes::Service::UndoToken::EXPIRES_IN)
    Themes::Service::UndoToken.issue(key) if written
  end
end
