require 'test_helper'

class WebauthnCredentialTest < ActiveSupport::TestCase
  test 'validates required attributes and external_id uniqueness' do
    user = users(:one)
    credential = user.webauthn_credentials.new(
      external_id: 'cred-1',
      name: '  MacBook Pro  ',
      public_key: 'pk-1',
      sign_count: 0,
      authentication_factor: :first_factor,
      discoverable: true,
      uv_initialized: true
    )

    assert credential.valid?
    assert_equal 'MacBook Pro', credential.name
    assert credential.save!

    duplicate = user.webauthn_credentials.new(
      external_id: 'cred-1',
      name: 'Other Key',
      public_key: 'pk-2',
      sign_count: 0
    )
    assert_not duplicate.valid?
    assert_includes duplicate.errors[:external_id], 'has already been taken'
  end

  test 'rejects blank or whitespace-only name and missing required fields' do
    user = users(:one)
    credential = user.webauthn_credentials.new(
      external_id: 'cred-blank',
      name: '   ',
      public_key: 'pk-blank',
      sign_count: 0
    )
    assert_not credential.valid?
    assert_includes credential.errors[:name], "can't be blank"

    empty = WebauthnCredential.new(sign_count: nil)
    assert_not empty.valid?
    assert_includes empty.errors[:user], 'must exist'
    assert_includes empty.errors[:external_id], "can't be blank"
    assert_includes empty.errors[:public_key], "can't be blank"
    assert_includes empty.errors[:name], "can't be blank"
    assert_includes empty.errors[:sign_count], "can't be blank"
  end

  test 'passkey scope filters first_factor credentials only' do
    user = users(:one)
    first = user.webauthn_credentials.create!(
      external_id: 'first-factor-cred',
      name: 'Passkey',
      public_key: 'pk-first',
      sign_count: 0,
      authentication_factor: :first_factor
    )
    second = user.webauthn_credentials.create!(
      external_id: 'second-factor-cred',
      name: 'Security Key',
      public_key: 'pk-second',
      sign_count: 0,
      authentication_factor: :second_factor
    )

    assert_includes user.passkeys, first
    assert_not_includes user.passkeys, second
  end

  test 'user ensure_webauthn_id! is idempotent, unique, and webauthn_user_name returns email' do
    user = users(:one)
    user.update_column(:webauthn_id, nil)

    generated = user.ensure_webauthn_id!
    assert generated.present?
    assert_equal generated, user.ensure_webauthn_id!
    assert_equal user.email, user.webauthn_user_name

    other = users(:two)
    other.webauthn_id = generated
    assert_not other.valid?
    assert_includes other.errors[:webauthn_id], 'has already been taken'
  end

  test 'destroying user destroys associated webauthn_credentials' do
    user = User.create!(
      first_name: 'Temp',
      email: 'temp-passkey@example.com',
      password: 'password123'
    )
    user.webauthn_credentials.create!(
      external_id: 'temp-cred',
      name: 'Temp Key',
      public_key: 'pk-temp',
      sign_count: 0
    )

    assert_difference 'WebauthnCredential.count', -1 do
      user.destroy!
    end
  end
end
