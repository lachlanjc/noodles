# frozen_string_literal: true

module Schemas
  class Grocery
    include OpenapiRuby::Components::Base

    schema(
      type: :object,
      required: %w[id name completed],
      properties: {
        id: { type: :integer, readOnly: true },
        name: { type: :string },
        completed: { type: :boolean },
        completed_at: { type: %i[string null], format: 'date-time' },
        created_at: { type: %i[string null], format: 'date-time' },
        updated_at: { type: %i[string null], format: 'date-time' }
      }
    )
  end
end
