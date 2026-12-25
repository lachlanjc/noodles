# frozen_string_literal: true

module Schemas
  class CollectionUpdateInput
    include OpenapiRuby::Components::Base

    schema(
      type: :object,
      properties: {
        name: { type: :string, minLength: 1 },
        description: { type: %i[string null] }
      }
    )
  end
end
