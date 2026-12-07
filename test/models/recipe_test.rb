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
    assert_not no_user.valid?
    assert_not_empty no_user.errors[:user_id]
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

  test 'enforces 5 MB img size limit for free users, 25 MB limit for subscribers, and image content type' do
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

    assert Recipe.new(title: 'Small Photo', user: free_user, img: build_png_blob.call(byte_size: 4.megabytes)).valid?

    oversized_free = Recipe.new(title: 'Too Big Photo', user: free_user, img: build_png_blob.call(byte_size: 6.megabytes))
    assert_not oversized_free.valid?
    assert oversized_free.errors[:img].any? { |m| m.include?('less than') }

    sub_user = users(:one)
    sub_user.update!(subscribed_at: Time.zone.now)
    assert sub_user.subscriber?

    assert Recipe.new(title: 'Sub OK Photo', user: sub_user, img: build_png_blob.call(byte_size: 6.megabytes)).valid?

    oversized_sub = Recipe.new(title: 'Sub Too Big Photo', user: sub_user, img: build_png_blob.call(byte_size: 26.megabytes))
    assert_not oversized_sub.valid?
    assert oversized_sub.errors[:img].any? { |m| m.include?('less than') }

    invalid_type_blob = ActiveStorage::Blob.create_and_upload!(
      io: StringIO.new('not an image'),
      filename: 'note.txt',
      content_type: 'text/plain'
    )
    invalid_type = Recipe.new(title: 'Bad Type Photo', user: free_user, img: invalid_type_blob)
    assert_not invalid_type.valid?
    assert invalid_type.errors[:img].any? { |m| m.include?('image') }
  end

  test 'duplicate_for resets legacy Paperclip columns on duplicated recipe' do
    original = Recipe.create!(
      title: 'Legacy Imaged Recipe',
      user: users(:one),
      img_file_name: 'legacy.jpg',
      img_content_type: 'image/jpeg',
      img_file_size: 1234
    )

    original.duplicate_for(users(:two))
    copy = users(:two).recipes.order(:id).last
    assert_nil copy.img_file_name
    assert_nil copy.img_content_type
    assert_nil copy.img_file_size
    assert_not copy.imaged?
  end

  test 'media_url returns absolute URL when attached and falls back cleanly when unimaged' do
    prev = ENV['SPLATTERED_URL']
    ENV['SPLATTERED_URL'] = nil
    unimaged = recipes(:one)
    assert_equal '/Good Cheese', unimaged.media_url

    png_bytes = "\x89PNG\r\n\x1a\n\x00\x00\x00\rIHDR\x00\x00\x00\x01\x00\x00\x00\x01\x08\x06\x00\x00\x00\x1f\x15\xc4\x89\x00\x00\x00\nIDATx\x9cc\x00\x01\x00\x00\x05\x00\x01\r\n-\xb4\x00\x00\x00\x00IEND\xaeB`\x82".b
    unimaged.img.attach(io: StringIO.new(png_bytes), filename: 'thumb.png', content_type: 'image/png')
    unimaged.reload

    assert_match %r{\Ahttp://getnoodl\.es/rails/active_storage/blobs/redirect/}, unimaged.media_url
  ensure
    ENV['SPLATTERED_URL'] = prev
  end
end
