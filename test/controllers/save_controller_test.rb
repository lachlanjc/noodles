require 'test_helper'

class SaveControllerTest < ActionController::TestCase
  include Devise::Test::ControllerHelpers

  setup do
    stub_recipe_scrapes!
  end

  test 'should prompt signup' do
    get :save, params: { url: 'http://cooking.nytimes.com/recipes/1016717-the-best-clam-chowder' }
    assert_redirected_to new_user_registration_url
    assert_not_nil flash[:danger]
  end

  test 'should save new recipe' do
    sign_in users(:one)
    assert_difference 'Recipe.count' do
      get :save, params: { url: 'https://www.epicurious.com/recipes/food/views/sheet-pan-grilled-cheese-56390006' }
    end
    assert_redirected_to recipe_url(Recipe.last)
    assert_not_empty flash[:success]
    assert_equal 'Sheet-Pan Grilled Cheese', Recipe.last.title
  end

  test 'should save internal recipe' do
    sign_in users(:one)
    assert_difference 'Recipe.count' do
      get :save, params: { url: 'https://getnoodl.es' + share_path(recipes(:one).shared_id) }
    end
    assert_redirected_to recipe_url(Recipe.last)
    assert_not_empty flash[:success]
    assert_equal recipes(:one).title, Recipe.last.title
  end

  test 'should fall back to web import when shared noodles recipe is not in local database' do
    sign_in users(:one)
    url = 'https://getnoodl.es/s/koe'
    json_ld = {
      '@context' => 'http://schema.org',
      '@type' => 'Recipe',
      'name' => 'Favorite Orange Cake',
      'description' => 'Dense, moist cake with bright citrus flavor.',
      'recipeIngredient' => ['2 medium oranges', '2 cups flour', nil],
      'recipeInstructions' => ['1. Boil oranges.', '2. Bake cake.'],
      'recipeYield' => '8 to 10',
      'author' => 'Helen Goh'
    }.to_json
    stub_request(:get, url)
      .to_return(
        status: 200,
        body: "<html><head><script type=\"application/ld+json\">#{json_ld}</script></head><body></body></html>",
        headers: { 'Content-Type' => 'text/html; charset=utf-8' }
      )

    assert_difference 'Recipe.count' do
      get :save, params: { url: url }
    end
    assert_redirected_to recipe_url(Recipe.last)
    assert_equal 'Favorite Orange Cake', Recipe.last.title
    assert_equal users(:one), Recipe.last.user
    assert_equal url, Recipe.last.source
  end

  test 'should recognize invalid url' do
    get :save, params: { url: 'hello' }
    assert_response :redirect
    assert_not_empty flash[:danger]
  end

  test 'should handle unsupported recipe url' do
    sign_in users(:one)
    url = 'https://example.com/not-a-recipe'
    stub_request(:get, url)
      .to_return(
        status: 200,
        body: '<html><body><h1>Not a recipe</h1></body></html>',
        headers: { 'Content-Type' => 'text/html; charset=utf-8' }
      )

    assert_no_difference 'Recipe.count' do
      get :save, params: { url: url }
    end
    assert_response :redirect
    assert_equal 'Noodles can’t import that now—but the developer has been notified.', flash[:danger]
  end
end
