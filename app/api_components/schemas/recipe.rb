# frozen_string_literal: true

module Schemas
  class Recipe < Schemas::RecipeSummary
    schema(
      properties: {
        ingredients: { type: %i[string null], description: 'Newline-delimited list of ingredients.' },
        instructions: { type: %i[string null], description: 'Markdown-formatted preparation instructions.' },
        notes: { type: %i[string null] },
        source: { type: %i[string null] },
        author: { type: %i[string null] },
        serves: { type: %i[string null] },
        created_at: { type: %i[string null], format: 'date-time' },
        updated_at: { type: %i[string null], format: 'date-time' }
      }
    )
  end
end
