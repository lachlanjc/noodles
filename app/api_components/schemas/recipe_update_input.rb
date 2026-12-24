# frozen_string_literal: true

module Schemas
  class RecipeUpdateInput
    include OpenapiRuby::Components::Base

    schema(
      type: :object,
      properties: {
        title: { type: :string, maxLength: 254 },
        description: { type: %i[string null] },
        ingredients: { type: %i[string null] },
        instructions: { type: %i[string null] },
        notes: { type: %i[string null] },
        source: { type: %i[string null] },
        author: { type: %i[string null] },
        serves: { type: %i[string null] },
        favorite: { type: :boolean },
        collections: {
          type: :array,
          items: { type: :string }
        }
      }
    )
  end
end
