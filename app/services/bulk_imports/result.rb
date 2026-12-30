# frozen_string_literal: true

module BulkImports
  Result = Data.define(
    :importer_key,
    :importer_label,
    :imported_count,
    :failed_count,
    :failed_items,
    :collections_created,
    :import_collection,
    :error
  ) do
    def success?
      error.nil?
    end

    def total_attempted
      imported_count + failed_count
    end
  end
end
