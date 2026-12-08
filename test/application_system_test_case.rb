require 'test_helper'
require 'selenium/webdriver'

Capybara.register_driver :headless_chromium do |app|
  options = Selenium::WebDriver::Chrome::Options.new
  options.add_argument('--headless=new')
  options.add_argument('--disable-gpu')
  options.add_argument('--no-sandbox')
  options.add_argument('--disable-dev-shm-usage')
  options.add_argument('--window-size=1400,1400')
  options.add_option('goog:loggingPrefs', { browser: 'ALL' })

  if ENV['CHROME_BIN'].present?
    options.binary = ENV['CHROME_BIN']
  elsif File.exist?('/usr/bin/chromium')
    options.binary = '/usr/bin/chromium'
  elsif File.exist?('/usr/bin/chromium-browser')
    options.binary = '/usr/bin/chromium-browser'
  elsif File.exist?('/usr/bin/google-chrome')
    options.binary = '/usr/bin/google-chrome'
  end

  driver_opts = {
    browser: :chrome,
    options: options
  }
  if ENV['CHROMEDRIVER_PATH'].present?
    driver_opts[:service] = Selenium::WebDriver::Service.chrome(path: ENV['CHROMEDRIVER_PATH'])
  end

  Capybara::Selenium::Driver.new(app, **driver_opts)
end

Capybara.server_host = 'localhost'
Capybara.default_max_wait_time = 5

class ApplicationSystemTestCase < ActionDispatch::SystemTestCase
  include Devise::Test::IntegrationHelpers

  driven_by :headless_chromium

  IGNORED_BROWSER_LOG_PATTERNS = [
    /fonts\.googleapis\.com/i,
    /fonts\.gstatic\.com/i,
    /heapanalytics/i,
    /intercom/i,
    /splattered\.example\.com/i,
    /github\.com\/lachlanjc\.png/i,
    /favicon\.ico/i,
    /apple-touch-icon/i,
    /manifest\.json/i
  ].freeze

  JS_RUNTIME_ERROR_PATTERN = /\b(Uncaught|TypeError|ReferenceError|SyntaxError)\b/
  LOCAL_JS_FAILURE_PATTERN = %r{https?://(?:localhost|127\.0\.0\.1)(?::\d+)?/(?:packs(?:-test)?|assets)/.*\.js}i

  setup do
    Rails.cache.clear
  end

  teardown do
    assert_no_js_errors!
    Rails.cache.clear
  end

  private

  def assert_no_js_errors!
    return unless page.driver.respond_to?(:browser)
    return unless page.driver.instance_variable_get(:@browser)

    ignored_patterns = IGNORED_BROWSER_LOG_PATTERNS.dup
    if ENV['SPLATTERED_URL'].present? && ENV['SPLATTERED_URL'].match?(%r{\Ahttps?://(?!(?:localhost|127\.0\.0\.1)\b)}i)
      ignored_patterns << /#{Regexp.escape(ENV['SPLATTERED_URL'])}/i
    end

    browser = page.driver.browser
    logs_api = browser.respond_to?(:logs) ? browser.logs : browser.manage.logs
    logs = logs_api.get(:browser)
    severe_logs = logs.select { |entry| entry.level == 'SEVERE' }
    unexpected = severe_logs.reject do |entry|
      msg = entry.message.to_s
      next false if msg.match?(JS_RUNTIME_ERROR_PATTERN)
      next false if msg.match?(LOCAL_JS_FAILURE_PATTERN)

      ignored_patterns.any? { |pattern| msg.match?(pattern) }
    end

    assert_empty unexpected.map(&:message),
                 "Unexpected browser SEVERE console errors:\n#{unexpected.map(&:message).join("\n")}"
  end
end
