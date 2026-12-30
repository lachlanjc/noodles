# frozen_string_literal: true

module BulkImports
  # Central registry of supported bulk recipe importers.
  class Registry
    IMPORTERS = [
      BulkImports::MelaImporter
    ].freeze

    def self.all
      IMPORTERS
    end

    def self.find(key)
      normalized = key.to_s.strip.downcase
      IMPORTERS.find { |importer| importer.key == normalized }
    end

    def self.fetch(key)
      find(key) || raise(UnknownImporterError, "Unknown importer: #{key}")
    end

    def self.supported?(key)
      find(key).present?
    end
  end
end
