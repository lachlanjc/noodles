source 'https://rubygems.org'
ruby '3.4.13'

git_source(:github) do |repo|
  repo = "#{repo}/#{repo}" unless repo.include?("/")
  "https://github.com/#{repo}.git"
end

gem 'dotenv-rails'

gem 'aws-actionmailer-ses', '~> 1.2'
gem 'aws-sdk-s3', '~> 1'
gem 'aws-sdk-ses', '~> 1'
gem 'cssbundling-rails', '~> 1.4'
gem 'devise', '~> 5.0'
gem 'devise-webauthn', '~> 0.6'
gem 'hangry'
gem 'html_to_plain_text'
gem 'httpx', '~> 1.9'
gem 'ingreedy'
gem 'jsbundling-rails', '~> 1.3'
gem 'kt-paperclip', '~> 8.0'
gem 'openapi-ruby', '~> 5.0'
gem 'pg', '~> 1.2'
gem 'prawn', '~> 2.5'
gem 'propshaft', '~> 1.3'
gem 'puma', '~> 7.2'
gem 'rails', '~> 8.1.4.1'
gem 'rails-controller-testing'
gem 'rake'
gem 'redcarpet', '~> 3.6'
gem 'safely_block'
# gem 'stripe'
gem 'turbolinks'
# gem 'twilio-ruby'

group :development do
  gem 'better_errors'
  gem 'binding_of_caller'
  gem 'foreman'
  gem 'web-console'
end

group :test do
  gem 'capybara', '~> 3.40'
  gem 'selenium-webdriver', '~> 4.24'
  gem 'webmock', '~> 3.18'
end
