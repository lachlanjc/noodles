# frozen_string_literal: true

module Schemas
  class ApiTokenInput
    include OpenapiRuby::Components::Base

    schema(
      type: :object,
      required: %w[name],
      properties: {
        name: { type: :string, maxLength: 100 },
        expires_at: { type: %i[string null], format: 'date-time' }
      }
    )
  end
end
