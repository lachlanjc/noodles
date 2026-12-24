# frozen_string_literal: true

require 'test_helper'

class ApiDocsAndValidationTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:one)
    @token = @user.api_tokens.create!(name: 'Validation Test')
    @auth_headers = {
      'Authorization' => "Bearer #{@token.plain_token}",
      'Content-Type' => 'application/json',
      'Accept' => 'application/json'
    }
  end

  test 'serves Swagger UI and public_api OpenAPI schema' do
    get '/api-docs'
    assert_response :success
    assert_includes response.body, 'swagger'

    get '/api-docs/schemas/public_api'
    assert_response :success
    assert_includes response.body, 'Noodles API'
  end

  test 'runtime request validation middleware rejects invalid request bodies with 400' do
    post '/api/v1/recipes',
         params: { favorite: 'not-a-boolean' }.to_json,
         headers: @auth_headers

    assert_response :bad_request
  end
end
