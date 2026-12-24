# frozen_string_literal: true

module Api
  module V1
    module Serialization
      extend ActiveSupport::Concern

      private

      def serialize_recipe_summary(recipe)
        RecipeListSerializer.serialize(recipe).merge(
          favorite: !!recipe.favorite,
          cooks_count: recipe.cooks_count.to_i,
          last_cooked_at: recipe.last_cooked_at&.iso8601,
          shared_id: recipe.shared_id
        )
      end

      def serialize_recipe(recipe)
        RecipeSerializer.serialize(recipe).merge(
          favorite: !!recipe.favorite,
          notes: recipe.notes,
          collections: Array(recipe.collections).map(&:to_s),
          cooks_count: recipe.cooks_count.to_i,
          last_cooked_at: recipe.last_cooked_at&.iso8601,
          created_at: recipe.created_at&.iso8601,
          updated_at: recipe.updated_at&.iso8601
        )
      end

      def serialize_collection_summary(collection)
        CollectionListSerializer.serialize(collection).merge(
          public_path: coll_share_path(collection.shared_id)
        )
      end

      def serialize_collection(collection)
        CollectionSerializer.serialize(collection).merge(
          recipes: collection.recipes.map { |r| serialize_recipe_summary(r) },
          created_at: collection.created_at&.iso8601,
          updated_at: collection.updated_at&.iso8601
        )
      end

      def serialize_grocery(grocery)
        GrocerySerializer.serialize(grocery).merge(
          completed: grocery.completed?,
          completed_at: grocery.completed_at&.iso8601,
          created_at: grocery.created_at&.iso8601,
          updated_at: grocery.updated_at&.iso8601
        )
      end

      def serialize_token(token, include_plain_token: false)
        payload = {
          id: token.id,
          name: token.name,
          token_prefix: token.token_prefix,
          last_used_at: token.last_used_at&.iso8601,
          expires_at: token.expires_at&.iso8601,
          created_at: token.created_at&.iso8601
        }
        payload[:token] = token.plain_token if include_plain_token
        payload
      end
    end
  end
end
