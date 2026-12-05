require 'test_helper'

class ScrapingHelperTest < ActionView::TestCase
  include ScrapingHelper

  setup do
    stub_recipe_scrapes!
  end

  def check_recipe(title, url)
    @recipe = master_scrape(url)
    assert_equal @recipe[:title], title
    assert_not_nil @recipe[:description]
    assert_not_nil @recipe[:ingredients]
    assert_not_nil @recipe[:instructions]
  end

  test 'nyt cooking import' do
    check_recipe('Bacon, Lettuce and Plum Sandwiches', 'http://cooking.nytimes.com/recipes/1012732-bacon-lettuce-and-plum-sandwiches')
  end

  test 'epicurious import' do
    check_recipe('Sheet-Pan Grilled Cheese', 'http://www.epicurious.com/recipes/food/views/sheet-pan-grilled-cheese-56390006')
  end

  test 'fw import' do
    check_recipe('Chocolate Chip Cookie Ice Cream Bars', 'https://www.foodandwine.com/recipes/chocolate-chip-cookie-ice-cream-bars')
  end

  test 'allrecipes import' do
    check_recipe('Peppered Shrimp Alfredo', 'http://allrecipes.com/recipe/133128/peppered-shrimp-alfredo/')
  end

  # test 'food52 import' do
  #   check_recipe('Carrot-Pineapple Cake with Cream Cheese Frosting', 'https://food52.com/recipes/38008-carrot-pineapple-cake-with-cream-cheese-frosting')
  # end

  test 'bon appetit import' do
    check_recipe('Chocolate Chunk–Pumpkin Seed Cookies', 'https://www.bonappetit.com/recipe/chocolate-chunk-pumpkin-seed-cookies')
  end

  test 'falls back to ld+json scraping when util.getnoodl.es returns 500' do
    url = 'https://cooking.nytimes.com/recipes/9999999-garlic-butter-noodles'
    stub_request(:get, 'https://util.getnoodl.es/api/scrape')
      .with(query: { 'url' => url })
      .to_return(status: 500, body: 'Internal Server Error')
    stub_request(:get, url)
      .to_return(
        status: 200,
        body: scraper_fixture('ld_json_recipe.html'),
        headers: { 'Content-Type' => 'text/html; charset=utf-8' }
      )

    recipe = master_scrape(url)
    assert_not_nil recipe
    assert_equal 'Garlic Butter Noodles', recipe[:title]
    assert_equal 'Quick, savory garlic butter noodles ready in 15 minutes.', recipe[:description]
    assert_includes recipe[:ingredients], '8 oz wheat noodles'
    assert_includes recipe[:instructions], 'Boil water in a large pot and cook the wheat noodles until al dente.'
    assert_equal '4 servings', recipe[:serves]
  end

  test 'returns nil when scraped recipe title is missing' do
    url = 'https://example.com/no-title-recipe'
    stub_request(:get, 'https://util.getnoodl.es/api/scrape')
      .with(query: { 'url' => url })
      .to_return(
        status: 200,
        body: { description: 'No title present', ingredients: ['1 cup water'] }.to_json,
        headers: { 'Content-Type' => 'application/json; charset=utf-8' }
      )

    assert_nil master_scrape(url)
  end
end

