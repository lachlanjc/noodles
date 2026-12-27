require 'test_helper'
require 'webauthn/fake_client'

class PasskeysTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  ORIGIN = 'http://localhost:3000'.freeze

  setup do
    @client = WebAuthn::FakeClient.new(ORIGIN)
  end

  teardown do
    Rails.cache.clear
  end

  test 'settings page shows empty passkeys state, named passkeys, and add/remove controls' do
    user = users(:one)
    sign_in user

    get settings_path
    assert_response :success
    assert_includes response.body, 'Passkeys'
    assert_includes response.body, 'Passkeys are an optional, faster & more secure way'
    assert_includes response.body, 'mcp.getnoodl.es'
    assert_includes response.body, 'https://noodles.apidocumentation.com'
    assert_includes response.body, 'No passkeys yet.'
    assert_includes response.body, 'Device name'
    assert_includes response.body, 'placeholder="Name of your current device"'
    assert_includes response.body, 'value="Add"'

    user.passkeys.create!(
      external_id: 'listed-cred-id',
      name: 'Kitchen iPad',
      public_key: 'pk-listed',
      sign_count: 0,
      discoverable: true,
      uv_initialized: true
    )

    get settings_path
    assert_response :success
    assert_includes response.body, 'Kitchen iPad'
    assert_includes response.body, 'Delete passkey'
    assert_not_includes response.body, 'No passkeys yet.'
  end

  test 'login, sign_in, and devise session pages render passkey sign-in button' do
    [log_in_path, sign_in_path, new_user_session_path].each do |path|
      get path
      assert_response :success
      assert_includes response.body, 'Sign in with a passkey'
      assert_includes response.body, 'webauthn-get'
      assert_includes response.body, 'type="module"'
    end
  end

  test 'GET /users/passkeys/new redirects to settings when signed in and sign in when signed out' do
    get new_user_passkey_path
    assert_redirected_to new_user_session_path

    sign_in users(:one)
    get new_user_passkey_path
    assert_redirected_to settings_path
  end

  test 'POST /users/passkey_registration_options requires auth and returns WebAuthn creation options' do
    post user_passkey_registration_options_path, as: :json
    assert_response :unauthorized

    user = users(:one)
    assert_nil user.webauthn_id
    sign_in user

    post user_passkey_registration_options_path, as: :json
    assert_response :success

    body = response.parsed_body
    assert body['challenge'].present?
    assert_equal user.email, body.dig('user', 'name')
    assert_equal 'required', body.dig('authenticatorSelection', 'residentKey')
    assert_equal 'required', body.dig('authenticatorSelection', 'userVerification')
    assert user.reload.webauthn_id.present?
  end

  test 'POST /users/passkeys registers a named passkey and redirects to settings' do
    user = users(:one)
    sign_in user

    post user_passkey_registration_options_path, as: :json
    assert_response :success
    challenge = response.parsed_body['challenge']

    credential = @client.create(challenge: challenge, user_verified: true)

    assert_difference -> { user.passkeys.count }, 1 do
      post user_passkeys_path, params: {
        name: '  Work Laptop  ',
        public_key_credential: credential.to_json
      }
    end

    assert_redirected_to settings_path
    assert_equal I18n.t('devise.passkeys.passkey_created'), flash[:notice]

    created = user.passkeys.order(:id).last
    assert_equal 'Work Laptop', created.name
    assert_equal true, created.discoverable
    assert_equal true, created.uv_initialized
  end

  test 'POST /users/passkeys rejects blank name, missing credential, or mismatched challenge' do
    user = users(:one)
    sign_in user

    post user_passkey_registration_options_path, as: :json
    challenge = response.parsed_body['challenge']
    valid_credential = @client.create(challenge: challenge, user_verified: true)

    assert_no_difference 'WebauthnCredential.count' do
      post user_passkeys_path, params: {
        name: '   ',
        public_key_credential: valid_credential.to_json
      }
    end
    assert_redirected_to settings_path
    assert_equal I18n.t('devise.failure.passkey_verification_failed'), flash[:alert]

    post user_passkey_registration_options_path, as: :json
    assert_no_difference 'WebauthnCredential.count' do
      post user_passkeys_path, params: { name: 'Missing Cred' }
    end
    assert_redirected_to settings_path
    assert_equal I18n.t('devise.failure.passkey_verification_failed'), flash[:alert]

    post user_passkey_registration_options_path, as: :json
    wrong_credential = @client.create(
      challenge: WebAuthn.configuration.encoder.encode('wrong-challenge'),
      user_verified: true
    )
    assert_no_difference 'WebauthnCredential.count' do
      post user_passkeys_path, params: {
        name: 'Bad Challenge',
        public_key_credential: wrong_credential.to_json
      }
    end
    assert_redirected_to settings_path
    assert_equal I18n.t('devise.failure.passkey_verification_failed'), flash[:alert]
  end

  test 'DELETE /users/passkeys/:id removes own passkey and protects other users passkeys' do
    user = users(:one)
    other = users(:two)

    own_passkey = user.passkeys.create!(
      external_id: 'own-passkey',
      name: 'My Passkey',
      public_key: 'pk-own',
      sign_count: 0
    )
    other_passkey = other.passkeys.create!(
      external_id: 'other-passkey',
      name: 'Other Passkey',
      public_key: 'pk-other',
      sign_count: 0
    )

    delete user_passkey_path(own_passkey)
    assert_redirected_to new_user_session_path

    sign_in user

    assert_no_difference 'WebauthnCredential.count' do
      delete user_passkey_path(other_passkey)
    end
    assert_redirected_to root_path
    assert other_passkey.reload.present?

    assert_difference -> { user.passkeys.count }, -1 do
      delete user_passkey_path(own_passkey)
    end
    assert_redirected_to settings_path
    assert_equal I18n.t('devise.passkeys.passkey_deleted'), flash[:notice]
  end

  test 'passkey authentication signs user in, increments sign_count, and respects remember_me' do
    user = users(:one)
    passkey = register_passkey_for(user, name: 'Primary Key')

    post user_passkey_authentication_options_path, as: :json
    assert_response :success
    challenge = response.parsed_body['challenge']

    assertion = @client.get(
      challenge: challenge,
      allow_credentials: [passkey.external_id],
      user_verified: true,
      user_handle: WebAuthn.configuration.encoder.decode(user.webauthn_id)
    )

    assert_difference -> { passkey.reload.sign_count }, 1 do
      assert_difference -> { user.reload.sign_in_count }, 1 do
        post user_session_path, params: {
          user: { remember_me: '0' },
          public_key_credential: assertion.to_json
        }
      end
    end

    assert_redirected_to recipes_path
    assert_nil cookies['remember_user_token']

    get recipes_path
    assert_response :success

    delete sign_out_path
    assert_redirected_to root_path

    post user_passkey_authentication_options_path, as: :json
    challenge_two = response.parsed_body['challenge']
    assertion_two = @client.get(
      challenge: challenge_two,
      allow_credentials: [passkey.external_id],
      user_verified: true,
      user_handle: WebAuthn.configuration.encoder.decode(user.webauthn_id)
    )

    post user_session_path, params: {
      user: { remember_me: '1' },
      public_key_credential: assertion_two.to_json
    }
    assert_redirected_to recipes_path
    assert cookies['remember_user_token'].present?
  end

  test 'passkey sign-in rejects unknown credential, invalid challenge, missing userHandle, or missing challenge' do
    user = users(:one)
    passkey = register_passkey_for(user, name: 'Auth Key')

    # Missing challenge in session
    assertion_no_session = @client.get(
      challenge: WebAuthn.configuration.encoder.encode(SecureRandom.random_bytes(32)),
      allow_credentials: [passkey.external_id],
      user_verified: true,
      user_handle: WebAuthn.configuration.encoder.decode(user.webauthn_id)
    )
    post user_session_path, params: {
      user: { remember_me: '0' },
      public_key_credential: assertion_no_session.to_json
    }
    assert_response :success
    assert_includes response.body, 'Sign in'
    get recipes_path
    assert_redirected_to new_user_registration_path

    # Invalid challenge
    post user_passkey_authentication_options_path, as: :json
    bad_challenge_assertion = @client.get(
      challenge: WebAuthn.configuration.encoder.encode('wrong-challenge'),
      allow_credentials: [passkey.external_id],
      user_verified: true,
      user_handle: WebAuthn.configuration.encoder.decode(user.webauthn_id)
    )
    post user_session_path, params: {
      user: { remember_me: '0' },
      public_key_credential: bad_challenge_assertion.to_json
    }
    assert_response :success
    assert_equal I18n.t('devise.failure.passkey_verification_failed'), flash[:alert]
    get recipes_path
    assert_redirected_to new_user_registration_path

    # Missing userHandle
    post user_passkey_authentication_options_path, as: :json
    challenge = response.parsed_body['challenge']
    missing_handle_assertion = @client.get(
      challenge: challenge,
      allow_credentials: [passkey.external_id],
      user_verified: true,
      user_handle: nil
    )
    post user_session_path, params: {
      user: { remember_me: '0' },
      public_key_credential: missing_handle_assertion.to_json
    }
    assert_response :success
    assert_equal I18n.t('devise.failure.passkey_not_found'), flash[:alert]
    get recipes_path
    assert_redirected_to new_user_registration_path

    # Unknown / deleted credential
    post user_passkey_authentication_options_path, as: :json
    challenge = response.parsed_body['challenge']
    unknown_cred_assertion = @client.get(
      challenge: challenge,
      allow_credentials: [passkey.external_id],
      user_verified: true,
      user_handle: WebAuthn.configuration.encoder.decode(user.webauthn_id)
    )
    passkey.destroy!
    post user_session_path, params: {
      user: { remember_me: '0' },
      public_key_credential: unknown_cred_assertion.to_json
    }
    assert_response :success
    assert_equal I18n.t('devise.failure.passkey_not_found'), flash[:alert]
    get recipes_path
    assert_redirected_to new_user_registration_path
  end

  test 'user with passkeys can still sign in normally with email and password' do
    user = users(:one)
    register_passkey_for(user, name: 'Backup Passkey')

    post user_session_path, params: {
      user: {
        email: user.email,
        password: 'password'
      }
    }
    assert_redirected_to recipes_path

    get recipes_path
    assert_response :success
  end

  private

  def register_passkey_for(user, name:)
    user.ensure_webauthn_id!
    challenge = WebAuthn.configuration.encoder.encode(SecureRandom.random_bytes(32))
    raw_credential = @client.create(challenge: challenge, user_verified: true)
    webauthn_credential = WebAuthn::Credential.from_create(raw_credential)

    user.passkeys.create!(
      external_id: webauthn_credential.id,
      name: name,
      public_key: webauthn_credential.public_key,
      sign_count: webauthn_credential.sign_count,
      discoverable: true,
      uv_initialized: true
    )
  end
end
