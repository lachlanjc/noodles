# frozen_string_literal: true

module Schemas
  class GroceryUpdateInput
    include OpenapiRuby::Components::Base

    schema(
      type: :object,
      properties: {
        name: { type: :string },
        completed_at: { type: %i[string null], format: 'date-time' }
      }
    )
  end
end
