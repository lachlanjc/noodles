# frozen_string_literal: true

module BulkImports
  # Abstract contract for bulk recipe importers.
  class BaseImporter
    def self.key
      raise NotImplementedError, "#{name} must implement .key"
    end

    def self.label
      raise NotImplementedError, "#{name} must implement .label"
    end

    def self.description
      ''
    end

    def self.button_label
      "Import from #{label}"
    end

    def self.accepted_extensions
      []
    end

    def self.accept_attribute
      accepted_extensions.join(',')
    end

    def self.max_file_size
      250.megabytes
    end

    def self.accepts_filename?(filename)
      ext = File.extname(filename.to_s).downcase
      accepted_extensions.include?(ext)
    end

    def initialize(files:)
      @files = Array(files).map do |file|
        {
          path: (file[:path] || file['path']).to_s,
          filename: (file[:filename] || file['filename']).to_s
        }
      end
    end

    def each_recipe(&block)
      raise NotImplementedError, "#{self.class.name} must implement #each_recipe"
    end

    private

    attr_reader :files
  end
end
