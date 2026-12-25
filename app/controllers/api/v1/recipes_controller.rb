# frozen_string_literal: true

module Api
  module V1
    class RecipesController < BaseController
      skip_before_action :authenticate_api_user!, only: :shared
      before_action :set_recipe, only: %i[show update destroy cook]

      def index
        recipes = current_user.recipes.order(updated_at: :desc)
        if params[:favorite].present?
          fav = ActiveModel::Type::Boolean.new.cast(params[:favorite])
          recipes = fav ? recipes.where(favorite: true) : recipes.where(favorite: [false, nil])
        end
        if params[:q].present?
          pattern = "%#{ActiveRecord::Base.sanitize_sql_like(params[:q].to_s.strip)}%"
          recipes = recipes.where(
            'title ILIKE :q OR description ILIKE :q OR ingredients ILIKE :q',
            q: pattern
          )
        end

        render json: { data: recipes.map { |recipe| serialize_recipe_summary(recipe) } }
      end

      def show
        render json: serialize_recipe(@recipe)
      end

      def shared
        recipe = Recipe.find_by!(shared_id: params[:shared_id])
        render json: serialize_recipe(recipe)
      end

      def create
        recipe = current_user.recipes.new(recipe_params(Schemas::RecipeInput))
        if recipe.save
          render json: serialize_recipe(recipe), status: :created
        else
          render_validation_errors(recipe)
        end
      end

      def update
        if @recipe.update(recipe_params(Schemas::RecipeUpdateInput))
          render json: serialize_recipe(@recipe)
        else
          render_validation_errors(@recipe)
        end
      end

      def destroy
        @recipe.destroy
        head :no_content
      end

      def cook
        @recipe.record_cook!
        render json: serialize_recipe(@recipe)
      end

      def import
        result = RecipeImporter.new(user: current_user, url: params[:url]).call
        if result.success?
          render json: serialize_recipe(result.recipe), status: :created
        else
          render json: { error: result.error }, status: :unprocessable_entity
        end
      end

      private

      def set_recipe
        @recipe = current_user.recipes.find(params[:id])
      end

      def recipe_params(schema_class)
        permitted = openapi_permit(schema_class).to_h
        if permitted.key?('collection_ids')
          allowed_ids = current_user.collections.pluck(:id)
          requested_ids = Array(permitted.delete('collection_ids')).filter_map { |id| Integer(id, exception: false) }
          permitted['collections'] = (requested_ids & allowed_ids).map(&:to_s)
        end
        permitted
      end
    end
  end
end
