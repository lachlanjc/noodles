# frozen_string_literal: true

module Schemas
  class CollectionInput < Schemas::CollectionUpdateInput
    schema(required: %w[name])
  end
end
