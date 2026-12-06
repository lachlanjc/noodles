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

    get sign_out_path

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

    get sign_out_path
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

  test 'sign out via GET /sign_out and DELETE /users/sign_out clears authentication' do
    post user_session_path, params: {
      user: {
        email: 'noodles@lachlanjc.com',
        password: 'password',
        remember_me: '1'
      }
    }
    assert_redirected_to recipes_path

    get sign_out_path
    assert_redirected_to root_path

    get recipes_path
    assert_redirected_to new_user_registration_path

    post user_session_path, params: {
      user: {
        email: 'noodles@lachlanjc.com',
        password: 'password'
      }
    }
    assert_redirected_to recipes_path

    delete destroy_user_session_path
    assert_redirected_to root_path

    get recipes_path
    assert_redirected_to new_user_registration_path
  end

  test 'legacy Rails 5.1 AES-256-CBC encrypted session cookie authenticates and rotates cleanly' do
    user = users(:one)
    key_generator = ActiveSupport::KeyGenerator.new(Rails.application.secret_key_base, iterations: 1000)
    secret = key_generator.generate_key('encrypted cookie', ActiveSupport::MessageEncryptor.key_len('aes-256-cbc'))
    sign_secret = key_generator.generate_key('signed encrypted cookie')
    legacy_encryptor = ActiveSupport::MessageEncryptor.new(
      secret,
      sign_secret,
      cipher: 'aes-256-cbc',
      digest: 'SHA1',
      serializer: ActiveSupport::MessageEncryptor::NullSerializer
    )

    session_payload = {
      'session_id' => SecureRandom.hex(16),
      'warden.user.user.key' => [[user.id], user.authenticatable_salt],
      'user_id' => user.id
    }
    legacy_cookie = legacy_encryptor.encrypt_and_sign(ActiveSupport::JSON.encode(session_payload))

    cookies['_noodles_session'] = legacy_cookie
    get recipes_path
    assert_response :success
    assert_includes response.body, 'Good Cheese'

    rotated_cookie = response.cookies['_noodles_session']
    assert rotated_cookie.present?
    assert_not_equal legacy_cookie, rotated_cookie

    get recipes_path
    assert_response :success
    assert_includes response.body, 'Good Cheese'
  end
end
