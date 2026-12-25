require 'application_system_test_case'

class PasskeysSystemTest < ApplicationSystemTestCase
  include Devise::Webauthn::Test::AuthenticatorHelpers

  setup do
    @prev_allowed_origins = WebAuthn.configuration.allowed_origins.dup
    @prev_rp_id = WebAuthn.configuration.rp_id

    server = Capybara.current_session.server
    WebAuthn.configuration.allowed_origins = ["http://#{server.host}:#{server.port}"]
    WebAuthn.configuration.rp_id = 'localhost'

    @authenticator = add_virtual_authenticator
  end

  teardown do
    @authenticator&.remove!
    WebAuthn.configuration.allowed_origins = @prev_allowed_origins
    WebAuthn.configuration.rp_id = @prev_rp_id
    WebauthnCredential.delete_all
    User.update_all(webauthn_id: nil)
  end

  test 'add, list, sign in with remember_me, and remove named passkeys' do
    user = users(:one)
    sign_in user

    visit settings_path
    assert_text 'No passkeys yet.'

    within('[data-passkey-container]') do
      fill_in 'Name of your current device', with: 'MacBook Pro'
      click_button 'Add'
    end

    assert_current_path settings_path
    assert_selector '[data-react-class="FlashContainer"] [data-behavior="flash"]', text: 'Passkey added!', visible: :all
    assert_selector 'li[data-passkey-item]', text: 'MacBook Pro'
    assert_no_text 'No passkeys yet.'

    within('[data-passkey-container]') do
      fill_in 'Name of your current device', with: 'Duplicate Key'
      click_button 'Add'
    end
    assert_selector '[data-passkey-error]',
                    text: 'This device or security key already has a passkey saved for your account.',
                    visible: true

    @authenticator.remove!
    @authenticator = add_virtual_authenticator

    within('[data-passkey-container]') do
      fill_in 'Name of your current device', with: 'YubiKey'
      click_button 'Add'
    end

    assert_current_path settings_path
    assert_selector 'li[data-passkey-item]', text: 'MacBook Pro'
    assert_selector 'li[data-passkey-item]', text: 'YubiKey'

    sign_out user
    visit log_in_path

    check 'Remember me'
    click_button 'Sign in with a passkey'

    assert_current_path recipes_path
    assert_selector 'h1', text: 'Recipes'
    assert_not_nil page.driver.browser.manage.cookie_named('remember_user_token')

    visit settings_path
    macbook_item = find('li[data-passkey-item]', text: 'MacBook Pro')
    accept_confirm('Remove passkey "MacBook Pro"?') do
      within(macbook_item) { find('button[aria-label="Delete passkey"]').click }
    end

    assert_current_path settings_path
    assert_selector '[data-react-class="FlashContainer"] [data-behavior="flash"]', text: 'Passkey removed.', visible: :all
    assert_no_selector 'li[data-passkey-item]', text: 'MacBook Pro'
    assert_selector 'li[data-passkey-item]', text: 'YubiKey'

    yubikey_item = find('li[data-passkey-item]', text: 'YubiKey')
    accept_confirm('Remove passkey "YubiKey"?') do
      within(yubikey_item) { find('button[aria-label="Delete passkey"]').click }
    end

    assert_current_path settings_path
    assert_no_selector 'li[data-passkey-item]'
    assert_text 'No passkeys yet.'
  end

  test 'Turbolinks navigation to settings adds passkey and login shows inline WebAuthn errors' do
    sign_in users(:one)
    visit recipes_path

    find('[data-behavior="menu_toggle"]').click
    click_link 'Settings'

    assert_current_path settings_path
    assert_selector 'h2', text: 'Passkeys'

    within('[data-passkey-container]') do
      fill_in 'Name of your current device', with: 'Travel Key'
      click_button 'Add'
    end

    assert_current_path settings_path
    assert_selector 'li[data-passkey-item]', text: 'Travel Key'

    sign_out users(:one)
    visit log_in_path

    assert_selector 'webauthn-get'
    execute_script(<<~JS)
      const el = document.querySelector('webauthn-get');
      const err = new DOMException('The operation either timed out or was not allowed.', 'NotAllowedError');
      el.dispatchEvent(new CustomEvent('webauthn:prompt:error', {
        detail: { error: err, action: 'get' },
        bubbles: true,
        cancelable: true
      }));
    JS

    assert_selector '[data-passkey-error]',
                    text: 'Passkey prompt was cancelled or timed out. Please try again.',
                    visible: true
  end
end
