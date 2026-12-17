require 'test_helper'

class ExploreHelperTest < ActionView::TestCase
  include ExploreHelper

  setup do
    stub_explore_searches!
  end

  test 'epicurious explore results' do
    results = find_explore_results('epicurious', 'pancakes')
    assert_not_empty results
    assert_equal "BA's Sheet-Pan Grilled Cheese", results.first['title']
  end

  test 'bon appetit explore results' do
    results = find_explore_results('bon_appetit', 'pancakes')
    assert_not_empty results
    assert_equal 'BA’s Best Buttermilk Pancakes', results.first['title']
  end

  test 'nyt explore results' do
    results = find_explore_results('nyt', 'pancakes')
    assert_not_empty results
    assert_equal 'Classic Buttermilk Pancakes', results.first['title']
  end

  test 'unknown explore source returns empty array' do
    assert_equal [], find_explore_results('allrecipes', 'pancakes')
    assert_equal [], find_explore_results(nil, 'pancakes')
  end

  test 'explore preview handles valid data and nil' do
    assert_nil prepare_explore_preview(nil)

    data = { title: 'Pancakes', description: '', ingredients: ['2 cups flour', '2 eggs'], instructions: '' }
    recipe = prepare_explore_preview(data)
    assert_not_nil recipe
    assert_equal 'Pancakes', recipe[:title]
  end
end
