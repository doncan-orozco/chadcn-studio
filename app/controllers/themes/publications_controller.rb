class Themes::PublicationsController < ApplicationController
  def create
    respond_to_result Themes::Operation::Publish.new.call(model: theme), notice: "Theme published"
  end

  def destroy
    respond_to_result Themes::Operation::Unpublish.new.call(model: theme), notice: "Theme unpublished"
  end

  private

  def theme = @theme ||= Theme.find(params[:theme_id])

  def from_export_dialog? = request.format.turbo_stream? && params[:from] == Components::Editor::ExportDialog::Body::ORIGIN

  # From the Export dialog a success answers with the dialog rebuilt on its new body; elsewhere it goes back to the editor.
  def respond_to_result(result, notice:)
    return render_dialog(result.value![:model]) if result.success? && from_export_dialog?

    if result.success?
      redirect_to edit_theme_path(result.value![:model]), notice: notice, status: :see_other
    else
      render Views::Themes::Edit.new(Themes::Presenter::Editor.new(result.failure[:model])), status: :unprocessable_entity
    end
  end

  # Publishing or unpublishing from inside the Export dialog: the dialog comes back open on the new body (links or draft offer), the toggle and the header state follow.
  # A list row's compact dialog (home or /themes) also gets the row link replaced, never the item around it, where the open dialog lives; on a page without that id it is a no-op.
  def render_dialog(model)
    sharing = Exports::Presenter::Sharing.new(model, base_url: request.base_url)
    from_row = params[:trigger] == Components::Editor::ExportDialog::Body::TRIGGER_ROW
    streams = [
      turbo_stream.replace(Components::Editor::ExportDialog.host_id(model.id), Components::Editor::ExportDialog.new(presenter: sharing, open: true, compact: from_row, unpublished: !model.published?)),
      turbo_stream.replace(Components::Editor::PublishToggle::FORM_ID, Components::Editor::PublishToggle.new(presenter: sharing)),
      turbo_stream.replace(Components::Editor::PublicationState::ID, Components::Editor::PublicationState.new(presenter: sharing))
    ]
    streams << row_stream(model) if from_row
    render turbo_stream: streams
  end

  def row_stream(model)
    card = Themes::Presenter::Card.new(model, base_url: request.base_url, fresh_ids: fresh_theme_ids)
    turbo_stream.replace(Components::Themes::Row.dom_id(model.id), Components::Themes::Row.new(card:))
  end
end
