# frozen_string_literal: true

module Schemas
  class GroceryUpdateInput
    include OpenapiRuby::Components::Base

    schema(
      type: :object,
      properties: {
        name: { type: :string, minLength: 1 },
        completed: { type: :boolean }
      }
    )
  end
end
