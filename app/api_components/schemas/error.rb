# frozen_string_literal: true

module Schemas
  class Error
    include OpenapiRuby::Components::Base

    schema(
      type: :object,
      required: %w[error],
      properties: {
        error: { type: :string },
        errors: {
          type: :array,
          items: { type: :string }
        }
      }
    )
  end
end
