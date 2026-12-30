# frozen_string_literal: true

module BulkImports
  Entry = Data.define(:recipe, :source_name, :error) do
    def self.success(recipe, source_name: nil)
      new(recipe: recipe, source_name: source_name, error: nil)
    end

    def self.failure(error, source_name: nil)
      new(recipe: nil, source_name: source_name, error: error)
    end

    def ok?
      error.nil? && recipe.present?
    end
  end
end
