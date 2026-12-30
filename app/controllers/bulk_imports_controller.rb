# frozen_string_literal: true

class BulkImportsController < ApplicationController
  before_action :please_sign_in

  def create
    importer = BulkImports::Registry.find(params[:importer])
    unless importer
      flash[:danger] = 'Unknown import source.'
      return redirect_to settings_path
    end

    uploaded_files = extract_uploaded_files
    validation_error = validate_files(uploaded_files, importer)
    if validation_error
      flash[:danger] = validation_error
      return redirect_to settings_path
    end

    staged = BulkImports::FileStager.stage(uploaded_files)
    begin
      BulkImportJob.perform_later(
        user_id: current_user.id,
        importer_key: importer.key,
        staging_dir: staged[:staging_dir],
        files: staged[:files]
      )
    rescue StandardError
      BulkImports::FileStager.cleanup(staged[:staging_dir])
      raise
    end

    flash[:success] = "Started importing from #{importer.label}. We’ll email #{current_user.email} when your recipes are ready."
    redirect_to settings_path
  end

  private

  def extract_uploaded_files
    raw = params[:files].presence || params[:file]
    Array(raw).grep(ActionDispatch::Http::UploadedFile)
  end

  def validate_files(files, importer)
    return 'Please choose a file to import.' if files.empty?
    return 'The selected file is empty.' if files.any? { |file| file.size <= 0 }

    total_size = files.sum(&:size)
    return 'That file is too large to import.' if total_size > importer.max_file_size

    invalid_file = files.find { |file| !importer.accepts_filename?(file.original_filename) }
    return "Please select a #{importer.accepted_extensions.join(' or ')} file." if invalid_file

    nil
  end
end
