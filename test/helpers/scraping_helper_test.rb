require 'test_helper'

class ScrapingHelperTest < ActionView::TestCase
  include ScrapingHelper

  setup do
    stub_recipe_scrapes!
  end

  def check_recipe(title, url)
    @recipe = master_scrape(url)
    assert_not_nil @recipe
    assert_equal title, @recipe[:title]
    assert_not_nil @recipe[:description]
    assert_not_nil @recipe[:ingredients]
    assert_not_nil @recipe[:instructions]
  end

  test 'nyt cooking import' do
    check_recipe('Garlic Butter Noodles', 'http://cooking.nytimes.com/recipes/1012732-bacon-lettuce-and-plum-sandwiches')
  end

  test 'epicurious import' do
    check_recipe('Sheet-Pan Grilled Cheese', 'http://www.epicurious.com/recipes/food/views/sheet-pan-grilled-cheese-56390006')
  end

  test 'bon appetit import' do
    check_recipe('Chocolate Chunk–Pumpkin Seed Cookies', 'https://www.bonappetit.com/recipe/chocolate-chunk-pumpkin-seed-cookies')
  end

  test 'scrapes ld+json directly from page' do
    url = 'https://cooking.nytimes.com/recipes/9999999-garlic-butter-noodles'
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

  test 'returns nil on HTTP 403 or 500 or missing title' do
    blocked_url = 'https://cooking.nytimes.com/recipes/1018180-blocked'
    stub_request(:get, blocked_url).to_return(status: 403, body: 'DataDome')
    assert_nil master_scrape(blocked_url)

    error_url = 'https://example.com/server-error'
    stub_request(:get, error_url).to_return(status: 500, body: 'Error')
    assert_nil master_scrape(error_url)

    no_title_url = 'https://example.com/no-title-recipe'
    stub_request(:get, no_title_url)
      .to_return(
        status: 200,
        body: '<script type="application/ld+json">{"@type":"Recipe","recipeIngredient":["1 cup water"]}</script>',
        headers: { 'Content-Type' => 'text/html; charset=utf-8' }
      )
    assert_nil master_scrape(no_title_url)
  end

  test 'clean_ingredients and clean_instructions preserve casing/temperatures and handle frozen strings' do
    ingredients = ['- 2 Tbsp. unsalted butter'.freeze, '• 1 tsp. Diamond Crystal kosher salt'.freeze, 'ab'.freeze]
    cleaned_ingredients = clean_ingredients(ingredients)
    assert_equal ['2 Tbsp. unsalted butter', '1 tsp. Diamond Crystal kosher salt'], cleaned_ingredients

    steps = [
      'Preparation'.freeze,
      '1. Preheat oven to 350°F.'.freeze,
      '350°F oven: bake for 20 minutes.'.freeze,
      'During preparation, whisk eggs.'.freeze,
      'Step 2) Serve warm.'.freeze
    ]
    cleaned_steps = clean_instructions(steps)
    assert_equal [
      'Preheat oven to 350°F.',
      '350°F oven: bake for 20 minutes.',
      'During preparation, whisk eggs.',
      'Serve warm.'
    ], cleaned_steps
  end
end
