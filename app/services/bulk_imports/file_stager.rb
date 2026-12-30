# frozen_string_literal: true

require 'fileutils'
require 'securerandom'

module BulkImports
  # Copies uploaded files into a per-job directory under tmp/imports and cleans up afterward.
  class FileStager
    DEFAULT_BASE_DIR = Rails.root.join('tmp', 'imports')

    def self.stage(uploaded_files, base_dir: DEFAULT_BASE_DIR)
      dir = Pathname.new(base_dir).join(SecureRandom.uuid)
      FileUtils.mkdir_p(dir)

      staged_files = Array(uploaded_files).each_with_index.map do |uploaded_file, idx|
        original_name = File.basename(uploaded_file.original_filename.to_s).presence || "import-#{idx}"
        sanitized = original_name.gsub(/[^a-zA-Z0-9._-]/, '_')
        dest = dir.join("#{idx}-#{sanitized}")
        FileUtils.cp(uploaded_file.tempfile.path, dest)
        { 'path' => dest.to_s, 'filename' => original_name }
      end

      { staging_dir: dir.to_s, files: staged_files }
    rescue StandardError
      FileUtils.rm_rf(dir) if dir
      raise
    end

    def self.cleanup(staging_dir, base_dir: DEFAULT_BASE_DIR)
      return if staging_dir.blank?

      expanded_base = Pathname.new(base_dir).expand_path
      expanded_target = Pathname.new(staging_dir).expand_path
      return unless expanded_target.dirname == expanded_base

      FileUtils.rm_rf(expanded_target)
    end
  end
end
