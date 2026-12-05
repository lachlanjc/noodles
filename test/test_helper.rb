ENV['RAILS_ENV'] ||= 'test'
require File.expand_path('../config/environment', __dir__)
require 'rails/test_help'
require 'rails/test_unit/reporter'
require 'webmock/minitest'

Rails::TestUnitReporter.class_eval do
  def format_rerun_snippet(result)
    location, line = result.source_location
    "bin/rails test #{relative_path_for(location)}:#{line}"
  rescue StandardError
    "#{result.klass}##{result.name}"
  end
end

WebMock.disable_net_connect!(allow_localhost: true)

module ScraperStubHelper
  SCRAPE_FIXTURES = {
    'cooking.nytimes.com/recipes/1016717-the-best-clam-chowder' => 'nyt_clam_chowder.json',
    'cooking.nytimes.com/recipes/1012732-bacon-lettuce-and-plum-sandwiches' => 'nyt_plum_sandwiches.json',
    'www.epicurious.com/recipes/food/views/sheet-pan-grilled-cheese-56390006' => 'epicurious_grilled_cheese.json',
    'epicurious.com/recipes/food/views/sheet-pan-grilled-cheese-56390006' => 'epicurious_grilled_cheese.json',
    'www.foodandwine.com/recipes/chocolate-chip-cookie-ice-cream-bars' => 'foodandwine_cookie_bars.json',
    'allrecipes.com/recipe/133128/peppered-shrimp-alfredo/' => 'allrecipes_shrimp_alfredo.json',
    'allrecipes.com/recipe/18433/irresistible-pecan-pie' => 'allrecipes_pecan_pie.json',
    'www.bonappetit.com/recipe/chocolate-chunk-pumpkin-seed-cookies' => 'bon_appetit_cookies.json'
  }.freeze

  def scraper_fixture_path(filename)
    Rails.root.join('test', 'fixtures', 'files', 'scrapers', filename)
  end

  def scraper_fixture(filename)
    File.read(scraper_fixture_path(filename), encoding: 'UTF-8')
  end

  def stub_explore_searches!
    stub_request(:get, %r{\Ahttps?://cooking\.nytimes\.com/search})
      .to_return(
        status: 200,
        body: scraper_fixture('nyt_search.html'),
        headers: { 'Content-Type' => 'text/html; charset=utf-8' }
      )

    stub_request(:get, %r{\Ahttps?://(www\.)?epicurious\.com/search/})
      .to_return(
        status: 200,
        body: scraper_fixture('epicurious_search.html'),
        headers: { 'Content-Type' => 'text/html; charset=utf-8' }
      )

    stub_request(:get, %r{\Ahttps?://(www\.)?allrecipes\.com/search/results/})
      .to_return(
        status: 200,
        body: scraper_fixture('allrecipes_search.html'),
        headers: { 'Content-Type' => 'text/html; charset=utf-8' }
      )
  end

  def stub_recipe_scrapes!
    SCRAPE_FIXTURES.each do |url_path, fixture_name|
      body = scraper_fixture(fixture_name)
      %w[http https].each do |scheme|
        stub_request(:get, 'https://util.getnoodl.es/api/scrape')
          .with(query: { 'url' => "#{scheme}://#{url_path}" })
          .to_return(
            status: 200,
            body: body,
            headers: { 'Content-Type' => 'application/json; charset=utf-8' }
          )
      end
    end
  end
end

class ActiveSupport::TestCase
  fixtures :all
  include ScraperStubHelper
end

