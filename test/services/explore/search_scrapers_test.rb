require 'test_helper'

module Explore
  class SearchScrapersTest < ActiveSupport::TestCase
    setup do
      stub_explore_searches!
    end

    test 'EpicuriousSearchScraper parses __PRELOADED_STATE__, decodes HTML, filters galleries and placeholders' do
      results = Explore::EpicuriousSearchScraper.new.scrape('pancakes')
      assert_equal 2, results.size

      first = results.first
      assert_equal 'https://www.epicurious.com/recipes/food/views/sheet-pan-grilled-cheese-56390006', first['url']
      assert_equal "BA's Sheet-Pan Grilled Cheese", first['title']
      assert_equal 'Crisp edges and melty cheddar; see our notes here.', first['description']
      assert_equal 'https://assets.epicurious.com/photos/5823a454790d95da5fc750bc/1:1/w_640,c_limit/Everyday-Pancakes-09112016.jpg', first['image']

      second = results.second
      assert_equal 'https://www.epicurious.com/recipes/food/views/blueberry-oatmeal-pancakes-358214', second['url']
      assert_equal 'Blueberry Oatmeal Pancakes', second['title']
      assert_equal 'Claire Saffitz', second['description']
      assert_nil second['image']
    end

    test 'EpicuriousSearchScraper handles grouped __PRELOADED_STATE__ items and second script assignment' do
      grouped_html = <<~HTML
        <html><body><script>
          window.__PRELOADED_STATE__ = {"transformed":{"search":{"items":[{"contentType":"recipe","items":[{"contentType":"recipe","url":"/recipes/food/views/grouped-pancakes","dangerousHed":"Grouped Pancakes","dangerousDek":"Fluffy stack.","image":{"sources":{"md":{"url":"https://assets.epicurious.com/p.jpg"}}}}]},{"contentType":"article","items":[{"contentType":"article","url":"/expert-advice/tips","dangerousHed":"Tips"}]}]}}};
          window.__EXTRA__ = {"ok":true};
        </script></body></html>
      HTML

      stub_request(:get, 'https://www.epicurious.com/search?q=grouped&content=recipe')
        .to_return(status: 200, body: grouped_html, headers: { 'Content-Type' => 'text/html; charset=utf-8' })

      results = Explore::EpicuriousSearchScraper.new.scrape('grouped')
      assert_equal 1, results.size
      assert_equal 'Grouped Pancakes', results.first['title']
      assert_equal 'https://www.epicurious.com/recipes/food/views/grouped-pancakes', results.first['url']
    end

    test 'BonAppetitSearchScraper parses __PRELOADED_STATE__, filters galleries and Null Recipe placeholders' do
      results = Explore::BonAppetitSearchScraper.new.scrape('pancakes')
      assert_equal 2, results.size

      first = results.first
      assert_equal 'https://www.bonappetit.com/recipe/bas-best-buttermilk-pancakes', first['url']
      assert_equal 'BA’s Best Buttermilk Pancakes', first['title']
      assert_equal 'Tall, tender, and golden buttermilk pancakes.', first['description']
      assert_equal 'https://assets.bonappetit.com/photos/63a1d33af7efad353540fc67/1:1/w_640,c_limit/LEDE-2.jpg', first['image']

      second = results.second
      assert_equal 'https://www.bonappetit.com/recipe/easy-fluffy-pancakes', second['url']
      assert_nil second['image']
    end

    test 'NytSearchScraper parses __NEXT_DATA__, filters collections and pattern images' do
      results = Explore::NytSearchScraper.new.scrape('pancakes')
      assert_equal 2, results.size

      first = results.first
      assert_equal 'https://cooking.nytimes.com/recipes/1018649-classic-buttermilk-pancakes', first['url']
      assert_equal 'Classic Buttermilk Pancakes', first['title']
      assert_equal 'Alison Roman – 25 minutes – Easy', first['description']
      assert_equal 'https://static01.nyt.com/images/2017/05/04/dining/buttermilk-pancakes/buttermilk-pancakes-mediumThreeByTwo440.jpg', first['image']

      second = results.second
      assert_equal 'https://cooking.nytimes.com/recipes/1018180-fluffy-ricotta-pancakes', second['url']
      assert_equal 'Melissa Clark – 30 minutes', second['description']
      assert_nil second['image']
    end

    test 'search scrapers return empty array for blank query, HTTP errors, or malformed JSON' do
      assert_equal [], Explore::EpicuriousSearchScraper.new.scrape('   ')

      stub_request(:get, 'https://www.epicurious.com/search?q=error&content=recipe')
        .to_return(status: 500, body: 'Server Error')
      assert_equal [], Explore::EpicuriousSearchScraper.new.scrape('error')

      stub_request(:get, 'https://www.bonappetit.com/search?q=forbidden&content=recipe')
        .to_return(status: 403, body: 'Forbidden')
      assert_equal [], Explore::BonAppetitSearchScraper.new.scrape('forbidden')

      stub_request(:get, 'https://cooking.nytimes.com/search?q=badjson&type=recipe')
        .to_return(status: 200, body: '<script id="__NEXT_DATA__">{invalid</script>')
      assert_equal [], Explore::NytSearchScraper.new.scrape('badjson')
    end
  end
end
