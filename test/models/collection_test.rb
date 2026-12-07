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

  test 'enforces 5 MB photo size limit for free users, 25 MB limit for subscribers, and image content type' do
    png_bytes = "\x89PNG\r\n\x1a\n\x00\x00\x00\rIHDR\x00\x00\x00\x01\x00\x00\x00\x01\x08\x06\x00\x00\x00\x1f\x15\xc4\x89\x00\x00\x00\nIDATx\x9cc\x00\x01\x00\x00\x05\x00\x01\r\n-\xb4\x00\x00\x00\x00IEND\xaeB`\x82".b
    build_png_blob = lambda do |byte_size:|
      blob = ActiveStorage::Blob.create_and_upload!(
        io: StringIO.new(png_bytes),
        filename: 'photo.png',
        content_type: 'image/png'
      )
      blob.update_column(:byte_size, byte_size)
      blob
    end

    free_user = users(:two)
    assert_not free_user.subscriber?

    small_collection = Collection.new(name: 'Small', user: free_user, photo: build_png_blob.call(byte_size: 4.megabytes))
    assert small_collection.valid?

    oversized_free = Collection.new(name: 'Too Big', user: free_user, photo: build_png_blob.call(byte_size: 6.megabytes))
    assert_not oversized_free.valid?
    assert oversized_free.errors[:photo].any? { |m| m.include?('less than') }

    sub_user = users(:one)
    sub_user.update!(subscribed_at: Time.zone.now)
    assert sub_user.subscriber?

    medium_sub = Collection.new(name: 'Sub OK', user: sub_user, photo: build_png_blob.call(byte_size: 6.megabytes))
    assert medium_sub.valid?

    oversized_sub = Collection.new(name: 'Sub Too Big', user: sub_user, photo: build_png_blob.call(byte_size: 26.megabytes))
    assert_not oversized_sub.valid?
    assert oversized_sub.errors[:photo].any? { |m| m.include?('less than') }

    invalid_type_blob = ActiveStorage::Blob.create_and_upload!(
      io: StringIO.new('not an image'),
      filename: 'note.txt',
      content_type: 'text/plain'
    )
    invalid_type = Collection.new(name: 'Invalid Type', user: free_user, photo: invalid_type_blob)
    assert_not invalid_type.valid?
    assert invalid_type.errors[:photo].any? { |m| m.include?('image') }
  end
end
