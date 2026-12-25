# frozen_string_literal: true

require 'test_helper'

class ApiV1MeAndAuthTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers
  include OpenapiRuby::Adapters::Minitest::DSL

  openapi_schema :public_api

  api_path '/api/v1/me' do
    get 'Get current user profile' do
      tags 'Auth'
      operationId 'getCurrentUser'
      produces 'application/json'
      security [{ BearerAuth: [] }]

      response 200, 'current user profile' do
        schema Schemas::User
      end
      response 401, 'unauthorized' do
        schema Schemas::Error
      end
    end
  end

  api_path '/api/v1/tokens' do
    get 'List API tokens' do
      tags 'Auth'
      operationId 'listApiTokens'
      produces 'application/json'
      security [{ BearerAuth: [] }]

      response 200, 'list of API tokens' do
        schema type: :object, required: %w[data], properties: { data: { type: :array, items: Schemas::ApiToken } }
      end
      response 401, 'unauthorized' do
        schema Schemas::Error
      end
    end

    post 'Create an API token' do
      tags 'Auth'
      operationId 'createApiToken'
      consumes 'application/json'
      produces 'application/json'
      security [{ BearerAuth: [] }]
      request_body required: true, content: { 'application/json' => { schema: Schemas::ApiTokenInput } }

      response 201, 'token created' do
        schema Schemas::ApiTokenWithSecret
      end
      response 401, 'unauthorized' do
        schema Schemas::Error
      end
      response 422, 'validation errors' do
        schema Schemas::Error
      end
    end
  end

  api_path '/api/v1/tokens/{id}' do
    parameter name: :id, in: :path, schema: { type: :integer }, required: true

    delete 'Revoke an API token' do
      tags 'Auth'
      operationId 'revokeApiToken'
      security [{ BearerAuth: [] }]

      response 204, 'token revoked'
      response 401, 'unauthorized' do
        schema Schemas::Error
      end
      response 404, 'token not found' do
        schema Schemas::Error
      end
    end
  end

  setup do
    @user = users(:one)
    @token = @user.api_tokens.create!(name: 'Test Suite')
    @auth_headers = { 'Authorization' => "Bearer #{@token.plain_token}" }
  end

  test 'GET /api/v1/me authenticates via Bearer token (case-insensitive scheme)' do
    assert_api_response :get, 200, api_path: '/api/v1/me', headers: @auth_headers do
      assert_equal @user.email, parsed_body['email']
      assert_equal @user.first_name, parsed_body['first_name']
    end

    assert_api_response :get, 200, api_path: '/api/v1/me',
                                   headers: { 'Authorization' => "bearer #{@token.plain_token}" } do
      assert_equal @user.id, parsed_body['id']
    end
  end

  test 'GET /api/v1/me falls back to Devise session cookie when no Bearer header is sent' do
    sign_in @user
    assert_api_response :get, 200, api_path: '/api/v1/me' do
      assert_equal @user.id, parsed_body['id']
    end
  end

  test 'GET /api/v1/me rejects invalid Bearer token even when signed in via session' do
    sign_in @user
    assert_api_response :get, 401, api_path: '/api/v1/me',
                                   headers: { 'Authorization' => 'Bearer ndl_bad_token' } do
      assert_equal 'Invalid or expired API token', parsed_body['error']
    end
  end

  test 'GET /api/v1/me returns 401 when unauthenticated' do
    assert_api_response :get, 401, api_path: '/api/v1/me' do
      assert_equal 'Authentication required', parsed_body['error']
    end
  end

  test 'GET, POST, DELETE /api/v1/tokens manages personal API tokens' do
    assert_api_response :get, 200, api_path: '/api/v1/tokens', headers: @auth_headers do
      assert_equal 1, parsed_body['data'].length
      assert_nil parsed_body['data'].first['token']
    end

    created_id = nil
    assert_api_response :post, 201, api_path: '/api/v1/tokens',
                                    headers: @auth_headers,
                                    body: { name: 'Raycast' } do
      created_id = parsed_body['id']
      assert parsed_body['token'].start_with?('ndl_')
    end

    assert_api_response :delete, 204, api_path: '/api/v1/tokens/{id}',
                                      path_params: { id: created_id },
                                      headers: @auth_headers

    assert_api_response :delete, 404, api_path: '/api/v1/tokens/{id}',
                                      path_params: { id: created_id },
                                      headers: @auth_headers
  end

  test 'POST /api/v1/tokens can mint a token via Devise session fallback' do
    sign_in @user
    assert_api_response :post, 201, api_path: '/api/v1/tokens',
                                    body: { name: 'Browser Session Token' } do
      assert parsed_body['token'].start_with?('ndl_')
      assert_equal 'Browser Session Token', parsed_body['name']
    end
  end
end
