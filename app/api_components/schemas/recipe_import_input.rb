# frozen_string_literal: true

module Schemas
  class RecipeImportInput
    include OpenapiRuby::Components::Base

    schema(
      type: :object,
      required: %w[url],
      properties: {
        url: { type: :string, format: 'uri', description: 'Web recipe URL or Noodles share URL to import.' }
      }
    )
  end
end
