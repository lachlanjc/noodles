# frozen_string_literal: true

module Schemas
  class RecipeSummary
    include OpenapiRuby::Components::Base

    schema(
      type: :object,
      required: %w[id title favorite notes photo web collections cooks_count path public_path],
      properties: {
        id: { type: :integer, readOnly: true },
        title: { type: :string },
        description: { type: %i[string null] },
        favorite: { type: :boolean },
        notes: { type: :boolean },
        photo: { type: :boolean },
        web: { type: :boolean },
        collections: { type: :boolean },
        cooks_count: { type: :integer },
        last_cooked_at: { type: %i[string null], format: 'date-time' },
        shared_id: { type: %i[string null] },
        path: { type: :string },
        public_path: { type: :string }
      }
    )
  end
end
