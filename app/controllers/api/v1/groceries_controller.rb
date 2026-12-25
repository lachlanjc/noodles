# frozen_string_literal: true

module Api
  module V1
    class GroceriesController < BaseController
      before_action :set_grocery, only: %i[update destroy]

      def index
        scope = case params[:status].to_s
                when 'past'
                  current_user.groceries.past
                when 'all'
                  current_user.groceries.order(created_at: :desc)
                else
                  current_user.groceries.active.order(created_at: :desc)
                end

        render json: { data: scope.map { |grocery| serialize_grocery(grocery) } }
      end

      def create
        grocery = current_user.groceries.new(grocery_params(Schemas::GroceryInput))
        if grocery.save
          render json: serialize_grocery(grocery), status: :created
        else
          render_validation_errors(grocery)
        end
      end

      def update
        if @grocery.update(grocery_params(Schemas::GroceryUpdateInput))
          render json: serialize_grocery(@grocery)
        else
          render_validation_errors(@grocery)
        end
      end

      def destroy
        @grocery.destroy
        head :no_content
      end

      private

      def set_grocery
        @grocery = current_user.groceries.find(params[:id])
      end

      def grocery_params(schema_class)
        permitted = openapi_permit(schema_class).to_h
        if permitted.key?('completed')
          completed = ActiveModel::Type::Boolean.new.cast(permitted.delete('completed'))
          permitted['completed_at'] = if completed
                                        @grocery&.completed_at || Time.current
                                      else
                                        nil
                                      end
        end
        permitted
      end
    end
  end
end
