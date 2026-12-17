require 'test_helper'

class ExploreControllerTest < ActionController::TestCase
  include Devise::Test::ControllerHelpers

  setup do
    stub_explore_searches!
    stub_recipe_scrapes!
  end

  test 'should get index' do
    sign_in users(:one)
    get :index
    assert_response :success
    assert_select '[data-behavior=explore_src_pick][data-src-name=epicurious]', text: 'Epicurious'
    assert_select '[data-behavior=explore_src_pick][data-src-name=bon_appetit]', text: 'Bon Appétit'
    assert_select '[data-behavior=explore_src_pick][data-src-name=nyt]', text: 'NYT Cooking'
  end

  test 'should get epicurious results' do
    get :results, params: { src: 'epicurious', q: 'pancakes' }
    assert_response :success
    assert_not_empty assigns(:results)
  end

  test 'should get bon appetit results' do
    get :results, params: { src: 'bon_appetit', q: 'pancakes' }
    assert_response :success
    assert_not_empty assigns(:results)
  end

  test 'should get nyt results' do
    get :results, params: { src: 'nyt', q: 'pancakes' }
    assert_response :success
    assert_not_empty assigns(:results)
  end

  test 'should handle unknown explore source gracefully' do
    get :results, params: { src: 'allrecipes', q: 'pancakes' }
    assert_response :success
    assert_empty assigns(:results)
  end

  test 'should get epicurious preview' do
    get :preview, params: { url: 'https://www.epicurious.com/recipes/food/views/sheet-pan-grilled-cheese-56390006' }
    assert_response :success
    r = assigns(:recipe)
    assert_not_nil r
    assert_match 'bread', r.ingredients
    assert_match 'baking sheet', r.instructions
    assert_equal 'Serves 6', r.serves
    assert_equal 'Mark Bittman', r.author
  end

  test 'should get bon appetit preview' do
    get :preview, params: { url: 'https://www.bonappetit.com/recipe/chocolate-chunk-pumpkin-seed-cookies' }
    assert_response :success
    r = assigns(:recipe)
    assert_not_nil r
    assert_match 'all-purpose flour', r.ingredients
    assert_match 'pumpkin seeds', r.instructions
    assert_equal 'Serves 4 (make about 16 cookies)', r.serves
    assert_equal 'Chris Morocco', r.author
  end

  test 'should render unavailable preview fallback when NYT returns 403 DataDome' do
    nyt_url = 'https://cooking.nytimes.com/recipes/1018180-perfect-buttermilk-pancakes'
    stub_request(:get, nyt_url).to_return(status: 403, body: 'DataDome')

    get :preview, params: { url: nyt_url }
    assert_response :success
    assert_nil assigns(:recipe)
    assert_select '[data-behavior=explore_preview_unavailable]'
    assert_select "a[href='#{nyt_url}']", text: /Open original recipe/
  end

  test 'should reject unsafe javascript URL in preview without reflecting into href' do
    get :preview, params: { url: 'javascript:alert(1)' }
    assert_response :success
    assert_nil assigns(:recipe)
    assert_select '[data-behavior=explore_preview_unavailable]'
    assert_select 'a[href^="javascript:"]', count: 0
  end
end
