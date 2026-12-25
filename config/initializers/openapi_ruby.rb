# frozen_string_literal: true

OpenapiRuby.configure do |config|
  config.schemas = {
    public_api: {
      openapi_version: '3.1.0',
      info: {
        title: 'Noodles API',
        version: 'v1',
        description: 'JSON API for Noodles recipes, collections, groceries, and personal API tokens.'
      },
      servers: [{ url: '/' }]
    }
  }

  config.component_paths = ['app/api_components']
  config.camelize_keys = false
  config.schema_output_dir = 'openapi'
  config.schema_output_format = :yaml

  config.request_validation = :enabled
  config.response_validation = :disabled
  config.test_request_validation = true
  config.ui_enabled = true
end
