# frozen_string_literal: true

module Schemas
  class Collection < Schemas::CollectionSummary
    schema(
      required: %w[id name recipes url],
      properties: {
        publisher: { type: %i[string null] },
        recipes: {
          type: :array,
          items: Schemas::RecipeSummary
        },
        created_at: { type: %i[string null], format: 'date-time' },
        updated_at: { type: %i[string null], format: 'date-time' }
      }
    )
  end
end
