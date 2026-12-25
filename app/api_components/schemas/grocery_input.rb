# frozen_string_literal: true

module Schemas
  class GroceryInput < Schemas::GroceryUpdateInput
    schema(required: %w[name])
  end
end
