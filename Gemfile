source 'https://rubygems.org'
ruby '3.2.11'

git_source(:github) do |repo|
  repo = "#{repo}/#{repo}" unless repo.include?("/")
  "https://github.com/#{repo}.git"
end

gem 'dotenv-rails'

gem 'aws-sdk-s3', '~> 1'
gem 'aws-sdk-ses', '~> 1'
gem 'aws-sdk-rails', '~> 3.13'
gem 'cssbundling-rails', '~> 1.4'
gem 'delayed_job', '~> 4.1.13'
gem 'delayed_job_active_record'
gem 'devise', '~> 4.9'
gem 'hangry'
gem 'html_to_plain_text'
gem 'ingreedy'
gem 'jsbundling-rails', '~> 1.3'
gem 'mechanize'
gem 'kt-paperclip', '~> 8.0'
gem 'pg', '~> 1.2'
gem 'prawn', '~> 2.5'
gem 'propshaft', '~> 1.3'
gem 'puma', '~> 5.6'
gem 'rails', '~> 7.0.10'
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
  # Rails 7.0 LineFiltering#run is incompatible with minitest 6
  gem 'minitest', '~> 5.1'
  gem 'selenium-webdriver', '~> 4.24'
  gem 'webmock', '~> 3.18'
end
