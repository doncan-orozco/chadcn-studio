# Undo of a delete: the signed token the list carried brings the theme back onto the list.
class Themes::RestorationsController < ApplicationController
  def create
    result = Themes::Operation::Restore.new.call(token: params[:token])

    if result.success?
      redirect_to themes_path, notice: "#{result.value![:model].name} restored", status: :see_other
    else
      redirect_to themes_path, alert: "That theme could not be restored", status: :see_other
    end
  end
end
