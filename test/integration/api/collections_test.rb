# frozen_string_literal: true

require 'test_helper'

class ApiV1CollectionsTest < ActionDispatch::IntegrationTest
  include OpenapiRuby::Adapters::Minitest::DSL

  openapi_schema :public_api

  api_path '/api/v1/collections' do
    get 'List collections' do
      tags 'Collections'
      operationId 'listCollections'
      produces 'application/json'
      security [{ BearerAuth: [] }]

      response 200, 'list of collections' do
        schema type: :object, required: %w[data], properties: { data: { type: :array, items: Schemas::CollectionSummary } }
      end
      response 401, 'unauthorized' do
        schema Schemas::Error
      end
    end

    post 'Create a collection' do
      tags 'Collections'
      operationId 'createCollection'
      consumes 'application/json'
      produces 'application/json'
      security [{ BearerAuth: [] }]
      request_body required: true, content: { 'application/json' => { schema: Schemas::CollectionInput } }

      response 201, 'collection created' do
        schema Schemas::Collection
      end
      response 401, 'unauthorized' do
        schema Schemas::Error
      end
      response 422, 'validation errors' do
        schema Schemas::Error
      end
    end
  end

  api_path '/api/v1/collections/{id}' do
    parameter name: :id, in: :path, schema: { type: :integer }, required: true

    get 'Get a collection' do
      tags 'Collections'
      operationId 'getCollection'
      produces 'application/json'
      security [{ BearerAuth: [] }]

      response 200, 'collection found' do
        schema Schemas::Collection
      end
      response 401, 'unauthorized' do
        schema Schemas::Error
      end
      response 404, 'collection not found' do
        schema Schemas::Error
      end
    end

    patch 'Update a collection' do
      tags 'Collections'
      operationId 'updateCollection'
      consumes 'application/json'
      produces 'application/json'
      security [{ BearerAuth: [] }]
      request_body required: true, content: { 'application/json' => { schema: Schemas::CollectionUpdateInput } }

      response 200, 'collection updated' do
        schema Schemas::Collection
      end
      response 401, 'unauthorized' do
        schema Schemas::Error
      end
      response 404, 'collection not found' do
        schema Schemas::Error
      end
      response 422, 'validation errors' do
        schema Schemas::Error
      end
    end

    delete 'Delete a collection' do
      tags 'Collections'
      operationId 'deleteCollection'
      security [{ BearerAuth: [] }]

      response 204, 'collection deleted'
      response 401, 'unauthorized' do
        schema Schemas::Error
      end
      response 404, 'collection not found' do
        schema Schemas::Error
      end
    end
  end

  api_path '/api/v1/shared/collections/{shared_id}' do
    parameter name: :shared_id, in: :path, schema: { type: :string }, required: true

    get 'Get a publicly shared collection' do
      tags 'Shared'
      operationId 'getSharedCollection'
      produces 'application/json'

      response 200, 'shared collection found' do
        schema Schemas::Collection
      end
      response 404, 'shared collection not found' do
        schema Schemas::Error
      end
    end
  end

  setup do
    @user = users(:one)
    @collection = collections(:one)
    @token = @user.api_tokens.create!(name: 'Collections API Test')
    @auth_headers = { 'Authorization' => "Bearer #{@token.plain_token}" }
  end

  test 'GET, POST, PATCH, DELETE /api/v1/collections lifecycle' do
    assert_api_response :get, 200, api_path: '/api/v1/collections', headers: @auth_headers do
      assert_includes parsed_body['data'].map { |c| c['id'] }, @collection.id
      assert_nil parsed_body['data'].first['image_url']
    end

    created_id = nil
    assert_api_response :post, 201, api_path: '/api/v1/collections',
                                    headers: @auth_headers,
                                    body: { name: 'Weeknight Dinners', description: 'Fast meals' } do
      created_id = parsed_body['id']
      assert_equal 'Weeknight Dinners', parsed_body['name']
    end

    assert_api_response :get, 200, api_path: '/api/v1/collections/{id}',
                                   path_params: { id: created_id },
                                   headers: @auth_headers do
      assert_equal 'Weeknight Dinners', parsed_body['name']
      assert_equal [], parsed_body['recipes']
    end

    assert_api_response :patch, 200, api_path: '/api/v1/collections/{id}',
                                     path_params: { id: created_id },
                                     headers: @auth_headers,
                                     body: { description: 'Under 30 minutes' } do
      assert_equal 'Under 30 minutes', parsed_body['description']
    end

    assert_api_response :delete, 204, api_path: '/api/v1/collections/{id}',
                                      path_params: { id: created_id },
                                      headers: @auth_headers

    assert_api_response :get, 404, api_path: '/api/v1/collections/{id}',
                                   path_params: { id: created_id },
                                   headers: @auth_headers
  end

  test 'GET /api/v1/shared/collections/{shared_id} returns shared collection without auth' do
    assert_api_response :get, 200, api_path: '/api/v1/shared/collections/{shared_id}',
                                   path_params: { shared_id: @collection.shared_id } do
      assert_equal @collection.name, parsed_body['name']
    end

    assert_api_response :get, 404, api_path: '/api/v1/shared/collections/{shared_id}',
                                   path_params: { shared_id: 'missing' }
  end
end
