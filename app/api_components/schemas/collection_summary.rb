# frozen_string_literal: true

module Schemas
  class CollectionSummary
    include OpenapiRuby::Components::Base

    schema(
      type: :object,
      required: %w[id name url],
      properties: {
        id: { type: :integer, readOnly: true },
        name: { type: :string },
        description: { type: %i[string null] },
        image_url: { type: %i[string null], format: 'uri' },
        shared_id: { type: %i[string null] },
        url: { type: :string, format: 'uri' },
        share_url: { type: %i[string null], format: 'uri' }
      }
    )
  end
end
