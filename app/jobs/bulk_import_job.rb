# frozen_string_literal: true

class BulkImportJob < ApplicationJob
  queue_as :default

  def perform(user_id:, importer_key:, staging_dir:, files:)
    user = User.find_by(id: user_id)
    return if user.nil?

    result = BulkImports::Runner.new(
      user: user,
      importer_key: importer_key,
      files: files
    ).call

    safely do
      RecipeImportMailer.with(user: user, result: result).completed.deliver_now
    end
  ensure
    BulkImports::FileStager.cleanup(staging_dir)
  end
end
