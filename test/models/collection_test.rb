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
    assert_not collection.valid?
    assert_not_empty collection.errors[:user_id]
  end

  test 'enforces 5 MB photo size limit for free users and 25 MB limit for subscribers' do
    free_user = users(:two)
    assert_not free_user.subscriber?

    small_collection = Collection.new(name: 'Small', user: free_user, photo_file_size: 4.megabytes)
    assert small_collection.valid?

    oversized_free = Collection.new(name: 'Too Big', user: free_user, photo_file_size: 6.megabytes)
    assert_not oversized_free.valid?
    assert_not_empty oversized_free.errors[:photo_file_size]

    sub_user = users(:one)
    sub_user.update!(subscribed_at: Time.zone.now)
    assert sub_user.subscriber?

    medium_sub = Collection.new(name: 'Sub OK', user: sub_user, photo_file_size: 6.megabytes)
    assert medium_sub.valid?

    oversized_sub = Collection.new(name: 'Sub Too Big', user: sub_user, photo_file_size: 26.megabytes)
    assert_not oversized_sub.valid?
    assert_not_empty oversized_sub.errors[:photo_file_size]
  end
end
