# frozen_string_literal: true

module SecuritySchemes
  class BearerAuth
    include OpenapiRuby::Components::Base

    component_type :securitySchemes

    schema(
      type: :http,
      scheme: :bearer,
      bearerFormat: 'API Token',
      description: 'Personal API token (prefixed with ndl_). Session cookies are also accepted for browser clients.'
    )
  end
end
