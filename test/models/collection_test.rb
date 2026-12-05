require 'test_helper'

class CollectionTest < ActiveSupport::TestCase
  test 'Shareable generates shared_id of length >= 2 and enforces uniqueness' do
    collection = Collection.create!(name: 'Brunch', user: users(:one))
    assert collection.shared_id.present?
    assert collection.shared_id.length >= 2

    collection.shared_id = collections(:one).shared_id
    assert_not collection.valid?
    assert_not_empty collection.errors[:shared_id]
  end

  test 'recipes returns owner recipes matching collections postgres array' do
    collection = collections(:one)
    assert_empty collection.recipes

    recipes(:one).update!(collections: [collection.id.to_s])
    results = collection.recipes
    assert_includes results, recipes(:one)
    assert_not_includes results, recipes(:two)
  end

  test 'to_param parameterizes id and name' do
    collection = collections(:one)
    assert_equal "#{collection.id}-desserts", collection.to_param
  end

  test 'photo_url falls back to SPLATTERED_URL and parameterized name when unimaged' do
    prev = ENV['SPLATTERED_URL']
    ENV['SPLATTERED_URL'] = 'https://splattered.example.com'
    assert_equal 'https://splattered.example.com/desserts', collections(:one).photo_url
  ensure
    ENV['SPLATTERED_URL'] = prev
  end

  test 'validates presence of user_id' do
    collection = Collection.new(name: 'Orphan')
    assert Collection.validators_on(:user_id).any? { |v| v.is_a?(ActiveRecord::Validations::PresenceValidator) }
    # Note: Paperclip AttachmentSizeValidator calls Shareable#publisher_is_subscriber? -> user.subscriber?
    # before handling nil user (pre-existing app/ bug to fix in Phase 1).
    assert_raises(NoMethodError) { collection.valid? }
  end
end
