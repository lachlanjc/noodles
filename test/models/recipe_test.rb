require 'test_helper'

class RecipeTest < ActiveSupport::TestCase
  test 'from web' do
    assert recipes(:two).from_web?
    assert_not recipes(:one).from_web?
  end

  test 'Shareable generates shared_id of length >= 2 and enforces uniqueness' do
    recipe = Recipe.create!(title: 'Spicy Ramen', user: users(:one))
    assert recipe.shared_id.present?
    assert recipe.shared_id.length >= 2

    recipe.shared_id = recipes(:one).shared_id
    assert_not recipe.valid?
    assert_not_empty recipe.errors[:shared_id]
  end

  test 'duplicate_for clones recipe for target user with source as public_url and favorite false' do
    original = Recipe.create!(
      title: 'Garlic Noodles',
      description: 'Savory and quick',
      ingredients: "Noodles\nGarlic\nButter",
      instructions: '1. Toss everything together.',
      favorite: true,
      user: users(:one)
    )

    returned_path = nil
    assert_difference 'Recipe.count', 1 do
      returned_path = original.duplicate_for(users(:two))
    end

    copy = users(:two).recipes.order(:id).last
    assert_equal original.title, copy.title
    assert_equal original.description, copy.description
    assert_equal original.public_url, copy.source
    assert_equal false, copy.favorite
    assert_not_equal original.shared_id, copy.shared_id
    assert_equal "/recipes/#{copy.to_param}", returned_path
  end

  test 'find_collections returns matching user collections' do
    recipe = recipes(:one)
    assert_empty recipe.find_collections

    recipe.update!(collections: [collections(:one).id.to_s])
    assert_equal [collections(:one)], recipe.find_collections
  end

  test 'collection_cleanup! removes blank strings on update' do
    recipe = recipes(:one)
    recipe.update!(collections: ['', collections(:one).id.to_s, '  '])
    assert_equal [collections(:one).id.to_s], recipe.reload.collections
  end

  test 'validates title presence and max length 254 and user_id presence' do
    blank_title = Recipe.new(title: '', user: users(:one))
    assert_not blank_title.valid?
    assert_not_empty blank_title.errors[:title]

    long_title = Recipe.new(title: 'a' * 255, user: users(:one))
    assert_not long_title.valid?
    assert_not_empty long_title.errors[:title]

    max_title = Recipe.new(title: 'a' * 254, user: users(:one))
    assert max_title.valid?

    no_user = Recipe.new(title: 'Orphan Recipe')
    assert Recipe.validators_on(:user_id).any? { |v| v.is_a?(ActiveRecord::Validations::PresenceValidator) }
    # Note: Paperclip AttachmentSizeValidator calls Shareable#publisher_is_subscriber? -> user.subscriber?
    # before handling nil user (pre-existing app/ bug to fix in Phase 1).
    assert_raises(NoMethodError) { no_user.valid? }
  end

  test 'to_param parameterizes id and title' do
    recipe = recipes(:one)
    assert_equal "#{recipe.id}-good-cheese", recipe.to_param
  end

  test 'photo_url falls back to SPLATTERED_URL when unimaged' do
    prev = ENV['SPLATTERED_URL']
    ENV['SPLATTERED_URL'] = 'https://splattered.example.com'
    assert_equal 'https://splattered.example.com/Good Cheese', recipes(:one).photo_url
  ensure
    ENV['SPLATTERED_URL'] = prev
  end
end
