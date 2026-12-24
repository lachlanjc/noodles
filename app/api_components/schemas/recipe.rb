# frozen_string_literal: true

module Schemas
  class Recipe
    include OpenapiRuby::Components::Base

    schema(
      type: :object,
      required: %w[id title favorite collections cooks_count user_id path public_path],
      properties: {
        id: { type: :integer, readOnly: true },
        title: { type: :string },
        description: { type: %i[string null] },
        ingredients: { type: %i[string null] },
        instructions: { type: %i[string null] },
        notes: { type: %i[string null] },
        source: { type: %i[string null] },
        author: { type: %i[string null] },
        serves: { type: %i[string null] },
        favorite: { type: :boolean },
        photo: { type: %i[string null] },
        collections: {
          type: :array,
          items: { type: :string }
        },
        cooks_count: { type: :integer },
        last_cooked_at: { type: %i[string null], format: 'date-time' },
        user_id: { type: :integer, readOnly: true },
        shared_id: { type: %i[string null] },
        path: { type: :string },
        public_path: { type: :string },
        created_at: { type: %i[string null], format: 'date-time' },
        updated_at: { type: %i[string null], format: 'date-time' }
      }
    )
  end
end
