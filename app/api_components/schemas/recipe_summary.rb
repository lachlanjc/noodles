# frozen_string_literal: true

module Schemas
  class RecipeSummary
    include OpenapiRuby::Components::Base

    schema(
      type: :object,
      required: %w[id title favorite collection_ids cooks_count url],
      properties: {
        id: { type: :integer, readOnly: true },
        title: { type: :string },
        description: { type: %i[string null] },
        image_url: { type: %i[string null], format: 'uri' },
        favorite: { type: :boolean },
        collection_ids: {
          type: :array,
          items: { type: :integer }
        },
        cooks_count: { type: :integer },
        last_cooked_at: { type: %i[string null], format: 'date-time' },
        shared_id: { type: %i[string null] },
        url: { type: :string, format: 'uri' },
        share_url: { type: %i[string null], format: 'uri' }
      }
    )
  end
end
