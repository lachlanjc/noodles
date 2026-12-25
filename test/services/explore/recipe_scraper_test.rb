require 'test_helper'

module Explore
  class RecipeScraperTest < ActiveSupport::TestCase
    setup do
      stub_recipe_scrapes!
      @scraper = Explore::RecipeScraper.new
    end

    test 'scrapes Epicurious JSON-LD recipe page' do
      recipe = @scraper.scrape('https://www.epicurious.com/recipes/food/views/sheet-pan-grilled-cheese-56390006')
      assert_not_nil recipe
      assert_equal 'Sheet-Pan Grilled Cheese', recipe[:title]
      assert_equal 'Mark Bittman', recipe[:author]
      assert_equal 'Serves 6', recipe[:serves]
      assert_includes recipe[:ingredients], '12 slices sourdough bread'
      assert_equal 2, recipe[:instructions].size
    end

    test 'scrapes Bon Appetit JSON-LD recipe page and normalizes serves' do
      recipe = @scraper.scrape('https://www.bonappetit.com/recipe/chocolate-chunk-pumpkin-seed-cookies')
      assert_not_nil recipe
      assert_equal 'Chocolate Chunk–Pumpkin Seed Cookies', recipe[:title]
      assert_equal 'Chris Morocco', recipe[:author]
      assert_equal 'Serves 4 (make about 16 cookies)', recipe[:serves]
      assert_includes recipe[:ingredients], '1 1/2 cups (200 g) all-purpose flour'
    end

    test 'resolves @graph, @id author references, HowToSection instructions, and array recipeYield' do
      html = <<~HTML
        <html>
          <head>
            <script type="application/ld+json">{"@context":"https://schema.org","@type":"WebSite","name":"Example"}</script>
            <script type="application/ld+json">
              {
                "@context": "https://schema.org",
                "@graph": [
                  {
                    "@type": "Person",
                    "@id": "https://example.com/#/schema/person/1",
                    "name": "Nagi Maehashi"
                  },
                  {
                    "@type": ["Recipe", "CreativeWork"],
                    "name": "Fluffy &amp; Light Pancakes",
                    "description": "<p>Tall diner pancakes.</p>",
                    "author": { "@id": "https://example.com/#/schema/person/1" },
                    "recipeYield": ["13", "13 pancakes"],
                    "recipeIngredient": ["1 cup flour", "2 eggs"],
                    "recipeInstructions": [
                      {
                        "@type": "HowToSection",
                        "name": "Batter",
                        "itemListElement": [
                          { "@type": "HowToStep", "text": "Whisk dry ingredients." },
                          { "@type": "HowToStep", "text": "Fold in wet ingredients." }
                        ]
                      }
                    ]
                  }
                ]
              }
            </script>
          </head>
        </html>
      HTML

      url = 'https://example.com/recipes/fluffy-pancakes'
      stub_request(:get, url).to_return(status: 200, body: html, headers: { 'Content-Type' => 'text/html; charset=utf-8' })

      recipe = @scraper.scrape(url)
      assert_not_nil recipe
      assert_equal 'Fluffy & Light Pancakes', recipe[:title]
      assert_equal 'Tall diner pancakes.', recipe[:description]
      assert_equal 'Nagi Maehashi', recipe[:author]
      assert_equal '13 pancakes', recipe[:serves]
      assert_equal ['1 cup flour', '2 eggs'], recipe[:ingredients]
      assert_equal ['Whisk dry ingredients.', 'Fold in wet ingredients.'], recipe[:instructions]
    end

    test 'falls back to microdata / Hangry when JSON-LD is absent' do
      html = <<~HTML
        <html>
          <body>
            <div itemscope itemtype="http://schema.org/Recipe">
              <h1 itemprop="name">Microdata Waffles</h1>
              <span itemprop="description">Crisp outside, tender inside.</span>
              <span itemprop="recipeYield">4 waffles</span>
              <span itemprop="author">Chef Alex</span>
              <ul>
                <li itemprop="recipeIngredient">2 cups flour</li>
                <li itemprop="recipeIngredient">2 eggs</li>
              </ul>
              <ol itemprop="recipeInstructions">
                <li>Mix batter until smooth.</li>
                <li>Cook in waffle iron until golden.</li>
              </ol>
            </div>
          </body>
        </html>
      HTML

      url = 'https://example.com/microdata-waffles'
      stub_request(:get, url).to_return(status: 200, body: html, headers: { 'Content-Type' => 'text/html; charset=utf-8' })

      recipe = @scraper.scrape(url)
      assert_not_nil recipe
      assert_equal 'Microdata Waffles', recipe[:title]
      assert_includes recipe[:ingredients], '2 cups flour'
      assert_includes recipe[:instructions].join(' '), 'Cook in waffle iron until golden.'
    end

    test 'returns nil for HTTP 403 DataDome, invalid URLs, and non-recipe pages' do
      nyt_url = 'https://cooking.nytimes.com/recipes/1018180-perfect-buttermilk-pancakes'
      stub_request(:get, nyt_url).to_return(status: 403, body: 'DataDome')
      assert_nil @scraper.scrape(nyt_url)

      assert_nil @scraper.scrape('javascript:alert(1)')
      assert_nil @scraper.scrape('http://127.0.0.1/recipe')

      non_recipe_url = 'https://example.com/not-a-recipe'
      stub_request(:get, non_recipe_url)
        .to_return(status: 200, body: '<html><body><h1>Not a recipe</h1></body></html>')
      assert_nil @scraper.scrape(non_recipe_url)
    end
  end
end
