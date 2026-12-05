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
      get :save, params: { url: 'http://cooking.nytimes.com/recipes/1016717-the-best-clam-chowder' }
    end
    assert_redirected_to recipe_url(Recipe.last)
    assert_not_empty flash[:success]
  end

  test 'should save internal recipe' do
    sign_in users(:one)
    assert_difference 'Recipe.count' do
      get :save, params: { url: 'https://getnoodl.es' + share_path(recipes(:one).shared_id) }
    end
    assert_redirected_to recipe_url(recipes(:one))
    assert_not_empty flash[:success]
    assert_equal recipes(:one).title, Recipe.last.title
  end

  test 'should recognize invalid url' do
    get :save, params: { url: 'hello' }
    assert_response :redirect
    assert_not_empty flash[:danger]
  end

  test 'should handle unsupported recipe url' do
    sign_in users(:one)
    url = 'https://example.com/not-a-recipe'
    stub_request(:get, 'https://util.getnoodl.es/api/scrape')
      .with(query: { 'url' => url })
      .to_return(status: 500, body: 'Internal Server Error')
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

