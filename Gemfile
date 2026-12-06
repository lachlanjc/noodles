source 'https://rubygems.org'
ruby '3.1.7'

git_source(:github) do |repo|
  repo = "#{repo}/#{repo}" unless repo.include?("/")
  "https://github.com/#{repo}.git"
end

gem 'dotenv-rails'

gem 'autoprefixer-rails', '~> 10.4'
gem 'aws-sdk-s3', '~> 1'
gem 'aws-sdk-ses', '~> 1'
gem 'aws-sdk-rails', '~> 3.13'
gem 'delayed_job', '~> 4.1.13'
gem 'delayed_job_active_record'
gem 'devise', '~> 4.9'
gem 'coffee-rails', '~> 5.0'
gem 'hangry'
gem 'html_to_plain_text'
gem 'ingreedy'
gem 'jquery-rails'
gem 'jsbundling-rails', '~> 1.3'
# ActiveSupport 6.1 passes quirks_mode: true to JSON (removed in json 3.0)
gem 'json', '~> 2.6'
gem 'mechanize'
gem 'kt-paperclip', '~> 8.0'
gem 'pg', '~> 1.2'
gem 'prawn', '~> 2.5'
gem 'puma', '~> 5.6'
gem 'rails', '~> 6.1.7.10'
gem 'rails-controller-testing'
gem 'rake'
gem 'redcarpet'
gem 'safely_block'
gem 'sass-rails'
gem 'sprockets', '~> 3.7'
# gem 'stripe'
gem 'turbolinks'
# gem 'twilio-ruby'
gem 'uglifier'

source 'https://rails-assets.org' do
  gem 'rails-assets-clipboard', '1.7.1'
  gem 'rails-assets-imagesloaded'
  gem 'rails-assets-lodash'
  gem 'rails-assets-masonry'
end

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
