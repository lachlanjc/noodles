# frozen_string_literal: true

module Api
  module V1
    module Serialization
      extend ActiveSupport::Concern

      private

      def normalize_image_url(url)
        return nil if url.blank?

        url.start_with?('//') ? "https:#{url}" : url
      end

      def serialize_recipe_summary(recipe)
        {
          id: recipe.id,
          title: recipe.title,
          description: recipe.description,
          image_url: recipe.imaged? ? normalize_image_url(recipe.img.url) : nil,
          favorite: !!recipe.favorite,
          collection_ids: Array(recipe.collections).filter_map { |id| Integer(id, exception: false) },
          cooks_count: recipe.cooks_count.to_i,
          last_cooked_at: recipe.last_cooked_at&.iso8601,
          shared_id: recipe.shared_id,
          url: recipe_url(recipe),
          share_url: recipe.shared_id.present? ? share_url(recipe.shared_id) : nil
        }
      end

      def serialize_recipe(recipe)
        serialize_recipe_summary(recipe).merge(
          ingredients: recipe.ingredients,
          instructions: recipe.instructions,
          notes: recipe.notes,
          source: recipe.source,
          author: recipe.author,
          serves: recipe.serves,
          created_at: recipe.created_at&.iso8601,
          updated_at: recipe.updated_at&.iso8601
        )
      end

      def serialize_collection_summary(collection)
        {
          id: collection.id,
          name: collection.name,
          description: collection.description,
          image_url: collection.imaged? ? normalize_image_url(collection.photo.url) : nil,
          shared_id: collection.shared_id,
          url: collection_url(collection),
          share_url: collection.shared_id.present? ? coll_share_url(collection.shared_id) : nil
        }
      end

      def serialize_collection(collection)
        serialize_collection_summary(collection).merge(
          publisher: collection.user&.first_name,
          recipes: collection.recipes.map { |r| serialize_recipe_summary(r) },
          created_at: collection.created_at&.iso8601,
          updated_at: collection.updated_at&.iso8601
        )
      end

      def serialize_grocery(grocery)
        {
          id: grocery.id,
          name: grocery.name,
          completed: grocery.completed?,
          completed_at: grocery.completed_at&.iso8601,
          created_at: grocery.created_at&.iso8601,
          updated_at: grocery.updated_at&.iso8601
        }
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
