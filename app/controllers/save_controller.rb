class SaveController < ApplicationController
  include ApplicationHelper

  before_action :validate_url
  before_action :please_sign_in

  def save
    result = RecipeImporter.new(user: current_user, url: params[:url]).call

    if result.success?
      @recipe = result.recipe
      msg = if result.status == :duplicated
              'Saved to your library.'
            else
              "Saved #{@recipe.title} from #{result.domain}."
            end
      action_supported msg
    elsif result.status == :unsupported
      EmailMeJob.perform_later(subject: 'Escargot issue', body: params[:url])
      action_unsupported
    else
      flash_or_text :danger, result.error.presence || 'Could not import recipe.'
      go_back unless request.xhr?
    end
  end

  private

  def validate_url
    unless RecipeImporter.valid_url?(params[:url])
      flash[:danger] = 'That isn’t a valid URL.'
      go_back
    end
  end

  def action_unsupported
    flash_or_text :danger, 'Noodles can’t import that now—but the developer has been notified.'
    go_back unless request.xhr?
  end

  def action_supported(msg)
    flash_or_text(:success, @recipe.id, msg)
    redirect_to @recipe unless request.xhr?
  end
end
