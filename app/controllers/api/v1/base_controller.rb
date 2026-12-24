# frozen_string_literal: true

module Api
  module V1
    class BaseController < ActionController::Base
      include OpenapiRuby::ControllerHelpers
      include Serialization

      protect_from_forgery with: :exception, unless: -> { !bearer_token.nil? }

      before_action :authenticate_api_user!

      rescue_from ActiveRecord::RecordNotFound, with: :render_not_found
      rescue_from ActionController::ParameterMissing, with: :render_bad_request
      rescue_from ActionController::InvalidAuthenticityToken, with: :render_invalid_csrf

      private

      attr_reader :current_api_token

      def current_user
        @current_api_user
      end

      def bearer_token
        return @bearer_token if defined?(@bearer_token)

        auth_header = request.authorization.to_s
        @bearer_token = auth_header.start_with?('Bearer ') ? auth_header.delete_prefix('Bearer ').strip : nil
      end

      def authenticate_api_user!
        if !bearer_token.nil?
          token = ApiToken.authenticate(bearer_token)
          if token
            @current_api_token = token
            @current_api_user = token.user
          else
            render json: { error: 'Invalid or expired API token' }, status: :unauthorized
          end
          return
        end

        if warden&.user(:user)
          @current_api_user = warden.user(:user)
        else
          render json: { error: 'Authentication required' }, status: :unauthorized
        end
      end

      def render_not_found
        render json: { error: 'Not found' }, status: :not_found
      end

      def render_bad_request(exception)
        render json: { error: exception.message }, status: :bad_request
      end

      def render_invalid_csrf
        render json: { error: 'Invalid authenticity token' }, status: :unprocessable_entity
      end

      def render_validation_errors(record)
        render json: {
          error: 'Validation failed',
          errors: record.errors.full_messages
        }, status: :unprocessable_entity
      end
    end
  end
end
