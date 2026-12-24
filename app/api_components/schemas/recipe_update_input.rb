# frozen_string_literal: true

module Schemas
  class RecipeUpdateInput
    include OpenapiRuby::Components::Base

    schema(
      type: :object,
      properties: {
        title: { type: :string, maxLength: 254 },
        description: { type: %i[string null] },
        ingredients: { type: %i[string null], description: 'Newline-delimited list of ingredients.' },
        instructions: { type: %i[string null], description: 'Markdown-formatted preparation instructions.' },
        notes: { type: %i[string null] },
        source: { type: %i[string null] },
        author: { type: %i[string null] },
        serves: { type: %i[string null] },
        favorite: { type: :boolean },
        collection_ids: {
          type: :array,
          items: { type: :integer }
        }
      }
    )
  end
end
