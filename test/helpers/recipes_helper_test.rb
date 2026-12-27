require 'test_helper'

class RecipesHelperTest < ActionView::TestCase
  include TextHelper
  include RecipesHelper

  test 'sample recipe' do
    r = Recipe.create(title: 'Pancakes', user_id: 1)
    r.update_attribute(:shared_id, 'sample')
    assert_not_nil sample_recipe
  end

  test 'recipe embed' do
    assert_not_empty recipe_embed(recipes(:one))
  end

  test 'embed script' do
    assert_not_empty embed_script(recipes(:one))
  end

  test 'embed code' do
    assert_not_empty embed_code(recipes(:one))
  end

  test 'embed html' do
    assert_not_empty embed_html(recipes(:one))
  end

  test 'processed ingredient' do
    assert_match 'hello', ingredient_processed('hello')
  end

  test 'processed instructions' do
    assert_match 'hello', instructions_processed('hello')
  end

  test 'notes blankslate' do
    assert_match 'No notes', notes_blankslate
  end

  test 'empty rendered notes' do
    assert_match 'No notes', notes_rendered(recipes(:no_details))
  end

  test 'rendered notes' do
    assert_match 'cheese', notes_rendered(recipes(:one))
  end

  test 'processed ingredient underlines parsed ingredient via Ingreedy' do
    assert_includes ingredient_processed('2 cups flour'), '<u>flour</u>'
  end

  test 'recipe_schema formats ingredients, HowToStep instructions, author, and metadata cleanly' do
    recipe = recipes(:one)
    recipe.update!(
      author: 'Helen Goh',
      description: '',
      serves: '',
      ingredients: "2 medium oranges  \n\n# Frosting\n\n- 1 cup sugar\n½ tsp vanilla extract",
      instructions: "1. Boil oranges.\n\n# Baking\n2. Bake cake."
    )

    schema = recipe_schema(recipe)
    assert_equal 'https://schema.org', schema[:'@context']
    assert_equal 'Recipe', schema[:'@type']
    assert_equal recipe.title, schema[:name]
    assert_equal recipe.created_at.iso8601, schema[:datePublished]
    assert_equal ['2 medium oranges', '1 cup sugar', '½ tsp vanilla extract'], schema[:recipeIngredient]
    assert_equal [
      { '@type': 'HowToStep', text: 'Boil oranges.' },
      { '@type': 'HowToStep', text: 'Bake cake.' }
    ], schema[:recipeInstructions]
    assert_equal({ '@type': 'Person', name: 'Helen Goh' }, schema[:author])
    assert_not schema.key?(:description)
    assert_not schema.key?(:recipeYield)
    assert_not schema[:provider].key?(:'@context')
  end
end
