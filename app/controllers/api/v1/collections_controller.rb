# frozen_string_literal: true

module Api
  module V1
    class CollectionsController < BaseController
      skip_before_action :authenticate_api_user!, only: :shared
      before_action :set_collection, only: %i[show update destroy]

      def index
        collections = current_user.collections.order(updated_at: :desc)
        render json: { data: collections.map { |collection| serialize_collection_summary(collection) } }
      end

      def show
        render json: serialize_collection(@collection)
      end

      def shared
        collection = Collection.includes(:user).find_by!(shared_id: params[:shared_id])
        render json: serialize_collection(collection)
      end

      def create
        collection = current_user.collections.new(openapi_permit(Schemas::CollectionInput))
        if collection.save
          render json: serialize_collection(collection), status: :created
        else
          render_validation_errors(collection)
        end
      end

      def update
        if @collection.update(openapi_permit(Schemas::CollectionUpdateInput))
          render json: serialize_collection(@collection)
        else
          render_validation_errors(@collection)
        end
      end

      def destroy
        @collection.destroy
        head :no_content
      end

      private

      def set_collection
        @collection = current_user.collections.find(params[:id])
      end
    end
  end
end
