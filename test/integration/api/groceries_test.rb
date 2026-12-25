# frozen_string_literal: true

require 'test_helper'

class ApiV1GroceriesTest < ActionDispatch::IntegrationTest
  include OpenapiRuby::Adapters::Minitest::DSL

  openapi_schema :public_api

  api_path '/api/v1/groceries' do
    get 'List groceries' do
      tags 'Groceries'
      operationId 'listGroceries'
      produces 'application/json'
      security [{ BearerAuth: [] }]
      parameter name: :status, in: :query,
                schema: { type: :string, enum: %w[active past all] },
                description: 'Filter by active (default), past, or all'

      response 200, 'list of groceries' do
        schema type: :object, required: %w[data], properties: { data: { type: :array, items: Schemas::Grocery } }
      end
      response 401, 'unauthorized' do
        schema Schemas::Error
      end
    end

    post 'Create a grocery item' do
      tags 'Groceries'
      operationId 'createGrocery'
      consumes 'application/json'
      produces 'application/json'
      security [{ BearerAuth: [] }]
      request_body required: true, content: { 'application/json' => { schema: Schemas::GroceryInput } }

      response 201, 'grocery item created' do
        schema Schemas::Grocery
      end
      response 401, 'unauthorized' do
        schema Schemas::Error
      end
      response 422, 'validation errors' do
        schema Schemas::Error
      end
    end
  end

  api_path '/api/v1/groceries/{id}' do
    parameter name: :id, in: :path, schema: { type: :integer }, required: true

    patch 'Update a grocery item' do
      tags 'Groceries'
      operationId 'updateGrocery'
      consumes 'application/json'
      produces 'application/json'
      security [{ BearerAuth: [] }]
      request_body required: true, content: { 'application/json' => { schema: Schemas::GroceryUpdateInput } }

      response 200, 'grocery item updated' do
        schema Schemas::Grocery
      end
      response 401, 'unauthorized' do
        schema Schemas::Error
      end
      response 404, 'grocery item not found' do
        schema Schemas::Error
      end
      response 422, 'validation errors' do
        schema Schemas::Error
      end
    end

    delete 'Delete a grocery item' do
      tags 'Groceries'
      operationId 'deleteGrocery'
      security [{ BearerAuth: [] }]

      response 204, 'grocery item deleted'
      response 401, 'unauthorized' do
        schema Schemas::Error
      end
      response 404, 'grocery item not found' do
        schema Schemas::Error
      end
    end
  end

  setup do
    @user = users(:one)
    @token = @user.api_tokens.create!(name: 'Groceries API Test')
    @auth_headers = { 'Authorization' => "Bearer #{@token.plain_token}" }
  end

  test 'GET, POST, PATCH, DELETE /api/v1/groceries lifecycle' do
    created_id = nil
    assert_api_response :post, 201, api_path: '/api/v1/groceries',
                                    headers: @auth_headers,
                                    body: { name: 'Pecorino Romano' } do
      created_id = parsed_body['id']
      assert_equal 'Pecorino Romano', parsed_body['name']
      assert_equal false, parsed_body['completed']
    end

    assert_api_response :get, 200, api_path: '/api/v1/groceries',
                                   headers: @auth_headers,
                                   params: { status: 'active' } do
      assert_includes parsed_body['data'].map { |g| g['id'] }, created_id
    end

    original_completed_at = nil
    assert_api_response :patch, 200, api_path: '/api/v1/groceries/{id}',
                                     path_params: { id: created_id },
                                     headers: @auth_headers,
                                     body: { completed: true } do
      assert_equal true, parsed_body['completed']
      assert_not_nil parsed_body['completed_at']
      original_completed_at = parsed_body['completed_at']
    end

    Grocery.find(created_id).update_column(:completed_at, 2.days.ago)
    expected_completed_at = Grocery.find(created_id).completed_at.iso8601

    assert_api_response :patch, 200, api_path: '/api/v1/groceries/{id}',
                                     path_params: { id: created_id },
                                     headers: @auth_headers,
                                     body: { name: 'Aged Pecorino', completed: true } do
      assert_equal 'Aged Pecorino', parsed_body['name']
      assert_equal expected_completed_at, parsed_body['completed_at']
      assert_not_equal original_completed_at, parsed_body['completed_at']
    end

    assert_api_response :get, 200, api_path: '/api/v1/groceries',
                                   headers: @auth_headers,
                                   params: { status: 'past' } do
      assert_includes parsed_body['data'].map { |g| g['id'] }, created_id
    end

    assert_api_response :patch, 200, api_path: '/api/v1/groceries/{id}',
                                     path_params: { id: created_id },
                                     headers: @auth_headers,
                                     body: { completed: false } do
      assert_equal false, parsed_body['completed']
      assert_nil parsed_body['completed_at']
    end

    assert_api_response :delete, 204, api_path: '/api/v1/groceries/{id}',
                                      path_params: { id: created_id },
                                      headers: @auth_headers

    assert_api_response :delete, 404, api_path: '/api/v1/groceries/{id}',
                                      path_params: { id: created_id },
                                      headers: @auth_headers
  end
end
