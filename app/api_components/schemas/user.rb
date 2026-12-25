# frozen_string_literal: true

module Schemas
  class User
    include OpenapiRuby::Components::Base

    schema(
      type: :object,
      required: %w[id email subscriber],
      properties: {
        id: { type: :integer, readOnly: true },
        email: { type: :string, format: 'email' },
        first_name: { type: %i[string null] },
        subscriber: { type: :boolean },
        created_at: { type: %i[string null], format: 'date-time' }
      }
    )
  end
end
