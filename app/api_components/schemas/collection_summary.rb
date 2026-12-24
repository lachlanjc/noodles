# frozen_string_literal: true

module Schemas
  class CollectionSummary
    include OpenapiRuby::Components::Base

    schema(
      type: :object,
      required: %w[id name photo user_id path public_path],
      properties: {
        id: { type: :integer, readOnly: true },
        name: { type: :string },
        description: { type: %i[string null] },
        photo: { type: :string },
        user_id: { type: :integer, readOnly: true },
        shared_id: { type: %i[string null] },
        path: { type: :string },
        public_path: { type: :string }
      }
    )
  end
end
