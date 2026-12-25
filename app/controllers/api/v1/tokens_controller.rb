# frozen_string_literal: true

module Api
  module V1
    class TokensController < BaseController
      def index
        tokens = current_user.api_tokens.order(created_at: :desc)
        render json: { data: tokens.map { |token| serialize_token(token) } }
      end

      def create
        token = current_user.api_tokens.new(openapi_permit(Schemas::ApiTokenInput))
        if token.save
          render json: serialize_token(token, include_plain_token: true), status: :created
        else
          render_validation_errors(token)
        end
      end

      def destroy
        token = current_user.api_tokens.find(params[:id])
        token.destroy
        head :no_content
      end
    end
  end
end
