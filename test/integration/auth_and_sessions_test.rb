require 'test_helper'

class AuthAndSessionsTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    ActionMailer::Base.deliveries.clear
  end

  teardown do
    Rails.cache.clear
    ActionMailer::Base.deliveries.clear
  end

  test 'root renders home when signed out and redirects to recipes when signed in' do
    get root_path
    assert_response :success
    assert_includes response.body, 'Noodles'

    sign_in users(:one)
    get root_path
    assert_redirected_to recipes_path
  end

  test 'sign up creates user and redirects to recipes or explore' do
    assert_difference 'User.count', 1 do
      post user_registration_path, params: {
        user: {
          first_name: 'New',
          email: 'newuser@example.com',
          password: 'password123',
          want_newsletter: '1'
        }
      }
    end
    assert_redirected_to recipes_path
    user = User.find_by!(email: 'newuser@example.com')
    assert_equal 'New', user.first_name
    assert_equal true, user.want_newsletter

    delete sign_out_path

    assert_difference 'User.count', 1 do
      post user_registration_path, params: {
        explore: '1',
        user: {
          first_name: 'Explorer',
          email: 'exploreuser@example.com',
          password: 'password123',
          want_newsletter: '1'
        }
      }
    end
    assert_redirected_to explore_path
  end

  test 'sign up with short password does not create user' do
    assert_no_difference 'User.count' do
      post user_registration_path, params: {
        user: {
          first_name: 'Short',
          email: 'short@example.com',
          password: 'short',
          want_newsletter: '1'
        }
      }
    end
    assert_response :success
    assert_includes response.body, 'is too short'
  end

  test 'sign in sets remember cookie and grants access to recipes' do
    post user_session_path, params: {
      user: {
        email: 'noodles@lachlanjc.com',
        password: 'password',
        remember_me: '1'
      }
    }
    assert_redirected_to recipes_path
    assert cookies['remember_user_token'].present?

    get recipes_path
    assert_response :success
  end

  test 'settings page and updating first_name without current_password' do
    sign_in users(:one)

    get settings_path
    assert_response :success
    assert_includes response.body, 'My account'

    patch user_registration_path, params: {
      user: {
        first_name: 'UpdatedName'
      }
    }
    assert_redirected_to recipes_path
    assert_equal 'UpdatedName', users(:one).reload.first_name
  end

  test 'settings page swaps Help and password sections and updates password in standalone form' do
    user = users(:one)
    sign_in user

    get settings_path
    assert_response :success

    assert_select '.meta-split > div:nth-child(1) h2', text: 'My account'
    assert_select '.meta-split > div:nth-child(1) h2', text: 'Change your password?'

    assert_select '.meta-split > div:nth-child(2) h2', text: 'Passkeys'
    assert_select '.meta-split > div:nth-child(2) h2', text: 'API keys'
    assert_select '.meta-split > div:nth-child(2) h2', text: 'Delete your account'

    patch user_registration_path, params: {
      user: {
        current_password: 'wrong-password',
        password: 'newpassword123'
      }
    }
    assert_response :success
    assert_select '#edit_user_password', text: /Those Noodles are a bit tangled/
    assert_select 'h2', text: 'Those Noodles are a bit tangled.', count: 1

    patch user_registration_path, params: {
      user: {
        current_password: 'password',
        password: 'newpassword123'
      }
    }
    assert_redirected_to recipes_path
    assert user.reload.valid_password?('newpassword123')
  end

  test 'password reset flow sends email, updates password, and allows sign in' do
    prev_mailer_host = ActionMailer::Base.default_url_options[:host]
    ActionMailer::Base.default_url_options[:host] ||= 'getnoodl.es'

    assert_difference 'ActionMailer::Base.deliveries.size', 1 do
      post user_password_path, params: {
        user: { email: users(:one).email }
      }
    end
    assert_redirected_to new_user_session_path

    mail = ActionMailer::Base.deliveries.last
    assert_equal [users(:one).email], mail.to
    body = (mail.html_part || mail).body.decoded
    token = body[/reset_password_token=([^"&\s<]+)/, 1]
    assert token.present?

    put user_password_path, params: {
      user: {
        reset_password_token: token,
        password: 'newpassword123',
        password_confirmation: 'newpassword123'
      }
    }
    assert_response :redirect

    delete sign_out_path
    assert_redirected_to root_path

    post user_session_path, params: {
      user: {
        email: users(:one).email,
        password: 'newpassword123'
      }
    }
    assert_redirected_to recipes_path

    get recipes_path
    assert_response :success
  ensure
    if prev_mailer_host.nil?
      ActionMailer::Base.default_url_options.delete(:host)
    else
      ActionMailer::Base.default_url_options[:host] = prev_mailer_host
    end
  end

  test 'sign out via DELETE /sign_out and DELETE /users/sign_out clears authentication without logging out other devices' do
    post user_session_path, params: {
      user: {
        email: 'noodles@lachlanjc.com',
        password: 'password',
        remember_me: '1'
      }
    }
    assert_redirected_to recipes_path
    other_device_token = cookies['remember_user_token']
    assert other_device_token.present?

    delete sign_out_path
    assert_redirected_to root_path

    get recipes_path
    assert_redirected_to new_user_registration_path

    # Signing out on one device must not invalidate remember tokens on other devices
    get recipes_path, headers: { 'HTTP_COOKIE' => "remember_user_token=#{other_device_token}" }
    assert_response :success

    delete destroy_user_session_path
    assert_redirected_to root_path

    get recipes_path
    assert_redirected_to new_user_registration_path
  end

  test 'unreadable pre-7.0 SHA1 session cookie fails closed without raising' do
    user = users(:one)
    sha1_key_generator = ActiveSupport::KeyGenerator.new(
      Rails.application.secret_key_base,
      iterations: 1000,
      hash_digest_class: OpenSSL::Digest::SHA1
    )

    gcm_salt = Rails.application.config.action_dispatch.authenticated_encrypted_cookie_salt
    gcm_secret = sha1_key_generator.generate_key(gcm_salt, ActiveSupport::MessageEncryptor.key_len)
    rails_61_encryptor = ActiveSupport::MessageEncryptor.new(
      gcm_secret,
      cipher: 'aes-256-gcm',
      serializer: ActiveSupport::MessageEncryptor::NullSerializer
    )

    session_payload = {
      'session_id' => SecureRandom.hex(16),
      'warden.user.user.key' => [[user.id], user.authenticatable_salt],
      'user_id' => user.id
    }
    cookies['_noodles_session'] = rails_61_encryptor.encrypt_and_sign(
      ActiveSupport::JSON.encode(session_payload),
      purpose: 'cookie._noodles_session'
    )

    get recipes_path
    assert_redirected_to new_user_registration_path
  end
end
