# frozen_string_literal: true

require 'test_helper'

class ApiV1RecipesTest < ActionDispatch::IntegrationTest
  include OpenapiRuby::Adapters::Minitest::DSL

  openapi_schema :public_api

  api_path '/api/v1/recipes' do
    get 'List recipes' do
      tags 'Recipes'
      operationId 'listRecipes'
      produces 'application/json'
      security [{ BearerAuth: [] }]
      parameter name: :q, in: :query, schema: { type: :string }, description: 'Search title, description, or ingredients'
      parameter name: :favorite, in: :query, schema: { type: :boolean }, description: 'Filter by favorite status'

      response 200, 'list of recipes' do
        schema type: :object, required: %w[data], properties: { data: { type: :array, items: Schemas::RecipeSummary } }
      end
      response 401, 'unauthorized' do
        schema Schemas::Error
      end
    end

    post 'Create a recipe' do
      tags 'Recipes'
      operationId 'createRecipe'
      consumes 'application/json'
      produces 'application/json'
      security [{ BearerAuth: [] }]
      request_body required: true, content: { 'application/json' => { schema: Schemas::RecipeInput } }

      response 201, 'recipe created' do
        schema Schemas::Recipe
      end
      response 401, 'unauthorized' do
        schema Schemas::Error
      end
      response 422, 'validation errors' do
        schema Schemas::Error
      end
    end
  end

  api_path '/api/v1/recipes/{id}' do
    parameter name: :id, in: :path, schema: { type: :integer }, required: true

    get 'Get a recipe' do
      tags 'Recipes'
      operationId 'getRecipe'
      produces 'application/json'
      security [{ BearerAuth: [] }]

      response 200, 'recipe found' do
        schema Schemas::Recipe
      end
      response 401, 'unauthorized' do
        schema Schemas::Error
      end
      response 404, 'recipe not found' do
        schema Schemas::Error
      end
    end

    patch 'Update a recipe' do
      tags 'Recipes'
      operationId 'updateRecipe'
      consumes 'application/json'
      produces 'application/json'
      security [{ BearerAuth: [] }]
      request_body required: true, content: { 'application/json' => { schema: Schemas::RecipeUpdateInput } }

      response 200, 'recipe updated' do
        schema Schemas::Recipe
      end
      response 401, 'unauthorized' do
        schema Schemas::Error
      end
      response 404, 'recipe not found' do
        schema Schemas::Error
      end
      response 422, 'validation errors' do
        schema Schemas::Error
      end
    end

    delete 'Delete a recipe' do
      tags 'Recipes'
      operationId 'deleteRecipe'
      security [{ BearerAuth: [] }]

      response 204, 'recipe deleted'
      response 401, 'unauthorized' do
        schema Schemas::Error
      end
      response 404, 'recipe not found' do
        schema Schemas::Error
      end
    end
  end

  api_path '/api/v1/recipes/{id}/cook' do
    parameter name: :id, in: :path, schema: { type: :integer }, required: true

    post 'Record cooking a recipe' do
      tags 'Recipes'
      operationId 'recordRecipeCook'
      produces 'application/json'
      security [{ BearerAuth: [] }]

      response 200, 'cook recorded' do
        schema Schemas::Recipe
      end
      response 401, 'unauthorized' do
        schema Schemas::Error
      end
      response 404, 'recipe not found' do
        schema Schemas::Error
      end
    end
  end

  api_path '/api/v1/recipes/import' do
    post 'Import a recipe from a URL' do
      tags 'Recipes'
      operationId 'importRecipe'
      consumes 'application/json'
      produces 'application/json'
      security [{ BearerAuth: [] }]
      request_body required: true, content: { 'application/json' => { schema: Schemas::RecipeImportInput } }

      response 201, 'recipe imported' do
        schema Schemas::Recipe
      end
      response 401, 'unauthorized' do
        schema Schemas::Error
      end
      response 422, 'invalid or unsupported URL' do
        schema Schemas::Error
      end
    end
  end

  api_path '/api/v1/shared/recipes/{shared_id}' do
    parameter name: :shared_id, in: :path, schema: { type: :string }, required: true

    get 'Get a publicly shared recipe' do
      tags 'Shared'
      operationId 'getSharedRecipe'
      produces 'application/json'

      response 200, 'shared recipe found' do
        schema Schemas::Recipe
      end
      response 404, 'shared recipe not found' do
        schema Schemas::Error
      end
    end
  end

  setup do
    @user = users(:one)
    @recipe = recipes(:one)
    @token = @user.api_tokens.create!(name: 'Recipes API Test')
    @auth_headers = { 'Authorization' => "Bearer #{@token.plain_token}" }
  end

  test 'GET /api/v1/recipes lists and filters recipes' do
    assert_api_response :get, 200, api_path: '/api/v1/recipes', headers: @auth_headers do
      assert_includes parsed_body['data'].map { |r| r['id'] }, @recipe.id
      assert_nil parsed_body['data'].first['web']
      assert_nil parsed_body['data'].first['user_id']
    end

    assert_api_response :get, 200, api_path: '/api/v1/recipes',
                                   headers: @auth_headers,
                                   params: { q: 'Cheese', favorite: false } do
      assert_equal 1, parsed_body['data'].length
      assert_equal 'Good Cheese', parsed_body['data'].first['title']
      assert_match %r{\Ahttps?://}, parsed_body['data'].first['url']
    end
  end

  test 'POST, GET, PATCH, DELETE /api/v1/recipes CRUD lifecycle' do
    collection = collections(:one)
    created_id = nil
    assert_api_response :post, 201, api_path: '/api/v1/recipes',
                                    headers: @auth_headers,
                                    body: {
                                      title: 'Cacio e Pepe',
                                      ingredients: "Pasta\nPecorino\nBlack pepper",
                                      instructions: '1. Boil pasta. 2. Emulsify.',
                                      favorite: true,
                                      collection_ids: [collection.id]
                                    } do
      created_id = parsed_body['id']
      assert_equal 'Cacio e Pepe', parsed_body['title']
      assert_equal true, parsed_body['favorite']
      assert_equal [collection.id], parsed_body['collection_ids']
      assert_nil parsed_body['image_url']
    end

    assert_api_response :get, 200, api_path: '/api/v1/recipes/{id}',
                                   path_params: { id: created_id },
                                   headers: @auth_headers do
      assert_equal 'Cacio e Pepe', parsed_body['title']
    end

    assert_api_response :patch, 200, api_path: '/api/v1/recipes/{id}',
                                     path_params: { id: created_id },
                                     headers: @auth_headers,
                                     body: { serves: '2', favorite: false, collection_ids: [] } do
      assert_equal '2', parsed_body['serves']
      assert_equal false, parsed_body['favorite']
      assert_equal [], parsed_body['collection_ids']
    end

    assert_api_response :delete, 204, api_path: '/api/v1/recipes/{id}',
                                      path_params: { id: created_id },
                                      headers: @auth_headers

    assert_api_response :get, 404, api_path: '/api/v1/recipes/{id}',
                                   path_params: { id: created_id },
                                   headers: @auth_headers
  end

  test 'POST /api/v1/recipes validates title presence' do
    assert_api_response :post, 422, api_path: '/api/v1/recipes',
                                    headers: @auth_headers,
                                    body: { title: '' } do
      assert_equal 'Validation failed', parsed_body['error']
    end
  end

  test 'POST /api/v1/recipes/{id}/cook increments cooks_count' do
    initial_count = @recipe.cooks_count.to_i
    assert_api_response :post, 200, api_path: '/api/v1/recipes/{id}/cook',
                                    path_params: { id: @recipe.id },
                                    headers: @auth_headers do
      assert_equal initial_count + 1, parsed_body['cooks_count']
      assert_not_nil parsed_body['last_cooked_at']
    end
  end

  test 'POST /api/v1/recipes/import imports a recipe from a web URL' do
    stub_recipe_scrapes!
    assert_api_response :post, 201, api_path: '/api/v1/recipes/import',
                                    headers: @auth_headers,
                                    body: { url: 'https://cooking.nytimes.com/recipes/1016717-the-best-clam-chowder' } do
      assert_predicate parsed_body['title'], :present?
    end
  end

  test 'GET /api/v1/recipes?favorite=false includes recipes with NULL favorite' do
    nil_fav = @user.recipes.create!(title: 'Null Favorite Soup', favorite: nil)
    assert_api_response :get, 200, api_path: '/api/v1/recipes',
                                   headers: @auth_headers,
                                   params: { favorite: false } do
      assert_includes parsed_body['data'].map { |r| r['id'] }, nil_fav.id
    end
  end

  test 'POST /api/v1/recipes/import imports a shared Noodles recipe without copying owner collections or cook history' do
    @recipe.update!(collections: [collections(:one).id.to_s], cooks_count: 4, last_cooked_at: 1.day.ago)
    other_user = users(:two)
    other_token = other_user.api_tokens.create!(name: 'Other User')

    assert_api_response :post, 201, api_path: '/api/v1/recipes/import',
                                    headers: { 'Authorization' => "Bearer #{other_token.plain_token}" },
                                    body: { url: "https://getnoodl.es/s/#{@recipe.shared_id}" } do
      assert_equal @recipe.title, parsed_body['title']
      assert_equal [], parsed_body['collection_ids']
      assert_equal 0, parsed_body['cooks_count']
      assert_nil parsed_body['last_cooked_at']
    end
  end

  test 'POST /api/v1/recipes/import does not treat non-Noodles URLs containing getnoodl.es/s/ as shared imports' do
    spoofed_url = "https://example.com/?r=getnoodl.es/s/#{@recipe.shared_id}"
    stub_request(:get, spoofed_url)
      .to_return(status: 200, body: '<html><body><p>Not a recipe</p></body></html>', headers: { 'Content-Type' => 'text/html' })

    assert_api_response :post, 422, api_path: '/api/v1/recipes/import',
                                    headers: @auth_headers,
                                    body: { url: spoofed_url } do
      assert_equal 'Could not import recipe from URL', parsed_body['error']
    end
  end

  test 'GET /api/v1/shared/recipes/{shared_id} returns shared recipe without auth' do
    assert_api_response :get, 200, api_path: '/api/v1/shared/recipes/{shared_id}',
                                   path_params: { shared_id: @recipe.shared_id } do
      assert_equal @recipe.title, parsed_body['title']
    end

    assert_api_response :get, 404, api_path: '/api/v1/shared/recipes/{shared_id}',
                                   path_params: { shared_id: 'does-not-exist' }
  end
end
