# frozen_string_literal: true

class RecipeImportMailer < ApplicationMailer
  include ActionView::Helpers::TextHelper

  default from: 'Noodles <noodles@lachlanjc.com>'

  def completed
    @user = params[:user]
    @result = params[:result]

    subject = if @result.imported_count.positive?
                "Imported #{pluralize(@result.imported_count, 'recipe')} from #{@result.importer_label}"
              else
                "Your #{@result.importer_label} import finished"
              end

    mail(to: @user.email, subject: subject)
  end
end
