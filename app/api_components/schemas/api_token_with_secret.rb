# frozen_string_literal: true

module Schemas
  class ApiTokenWithSecret < Schemas::ApiToken
    schema(
      required: %w[id name token_prefix token],
      properties: {
        token: { type: :string, description: 'Plaintext Bearer token returned only once upon creation.' }
      }
    )
  end
end
