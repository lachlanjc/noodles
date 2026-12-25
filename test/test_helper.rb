ENV['RAILS_ENV'] ||= 'test'
require File.expand_path('../config/environment', __dir__)
require 'rails/test_help'
require 'openapi_ruby/minitest'
require 'webmock'
require 'httpx'
require 'httpx/adapters/webmock'
require 'webmock/minitest'

WebMock.disable_net_connect!(allow_localhost: true)

module ScraperStubHelper
  SCRAPE_FIXTURES = {
    'cooking.nytimes.com/recipes/1016717-the-best-clam-chowder' => 'ld_json_recipe.html',
    'cooking.nytimes.com/recipes/1012732-bacon-lettuce-and-plum-sandwiches' => 'ld_json_recipe.html',
    'www.epicurious.com/recipes/food/views/sheet-pan-grilled-cheese-56390006' => 'epicurious_recipe.html',
    'epicurious.com/recipes/food/views/sheet-pan-grilled-cheese-56390006' => 'epicurious_recipe.html',
    'www.bonappetit.com/recipe/chocolate-chunk-pumpkin-seed-cookies' => 'bon_appetit_recipe.html',
    'www.bonappetit.com/recipe/bas-best-buttermilk-pancakes' => 'bon_appetit_recipe.html'
  }.freeze

  def scraper_fixture_path(filename)
    Rails.root.join('test', 'fixtures', 'files', 'scrapers', filename)
  end

  def scraper_fixture(filename)
    File.read(scraper_fixture_path(filename), encoding: 'UTF-8')
  end

  def stub_explore_searches!
    stub_request(:get, %r{\Ahttps://cooking\.nytimes\.com/search})
      .to_return(
        status: 200,
        body: scraper_fixture('nyt_search.html'),
        headers: { 'Content-Type' => 'text/html; charset=utf-8' }
      )

    stub_request(:get, %r{\Ahttps://www\.epicurious\.com/search})
      .to_return(
        status: 200,
        body: scraper_fixture('epicurious_search.html'),
        headers: { 'Content-Type' => 'text/html; charset=utf-8' }
      )

    stub_request(:get, %r{\Ahttps://www\.bonappetit\.com/search})
      .to_return(
        status: 200,
        body: scraper_fixture('bon_appetit_search.html'),
        headers: { 'Content-Type' => 'text/html; charset=utf-8' }
      )
  end

  def stub_recipe_scrapes!
    SCRAPE_FIXTURES.each do |url_path, fixture_name|
      body = scraper_fixture(fixture_name)
      %w[http https].each do |scheme|
        stub_request(:get, "#{scheme}://#{url_path}")
          .to_return(
            status: 200,
            body: body,
            headers: { 'Content-Type' => 'text/html; charset=utf-8' }
          )
      end
    end
  end
end

class ActiveSupport::TestCase
  fixtures :all
  include ScraperStubHelper
end
