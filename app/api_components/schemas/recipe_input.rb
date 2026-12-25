# frozen_string_literal: true

module Schemas
  class RecipeInput < Schemas::RecipeUpdateInput
    schema(required: %w[title])
  end
end
