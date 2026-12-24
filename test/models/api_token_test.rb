# frozen_string_literal: true

require 'test_helper'

class ApiTokenTest < ActiveSupport::TestCase
  test 'generates prefixed token and stores only SHA-256 digest' do
    user = users(:one)
    token = user.api_tokens.create!(name: 'CLI')

    assert token.plain_token.start_with?('ndl_')
    assert_equal token.plain_token[0, 12], token.token_prefix
    assert_equal ApiToken.digest(token.plain_token), token.token_digest
    assert_not_equal token.plain_token, token.token_digest
  end

  test 'authenticates valid token and updates last_used_at' do
    user = users(:one)
    token = user.api_tokens.create!(name: 'Mobile')
    raw = token.plain_token

    found = ApiToken.authenticate(raw)
    assert_equal token.id, found.id
    assert_equal user.id, found.user_id
    assert_not_nil found.reload.last_used_at
  end

  test 'rejects invalid or expired tokens' do
    user = users(:one)
    expired = user.api_tokens.create!(name: 'Expired', expires_at: 1.hour.ago)

    assert_nil ApiToken.authenticate(expired.plain_token)
    assert_nil ApiToken.authenticate('ndl_invalid_token')
    assert_nil ApiToken.authenticate('')
    assert expired.expired?
  end
end
