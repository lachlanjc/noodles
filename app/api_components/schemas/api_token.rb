# frozen_string_literal: true

module Schemas
  class ApiToken
    include OpenapiRuby::Components::Base

    schema(
      type: :object,
      required: %w[id name token_prefix],
      properties: {
        id: { type: :integer, readOnly: true },
        name: { type: :string },
        token_prefix: { type: :string },
        last_used_at: { type: %i[string null], format: 'date-time' },
        expires_at: { type: %i[string null], format: 'date-time' },
        created_at: { type: %i[string null], format: 'date-time' }
      }
    )
  end
end
