require 'test_helper'
require 'active_storage/service/s3_service'

class ActiveStorageAndSesTest < ActiveSupport::TestCase
  include ActiveJob::TestHelper

  test 'AttachableImage preserves legacy Paperclip S3 keys and fallback URLs for Recipe and Collection' do
    recipe = Recipe.new(
      id: 42,
      img_file_name: 'pasta.jpg',
      img_content_type: 'image/jpeg',
      img_file_size: 1234
    )
    assert_equal 'recipes/42/img/original.jpg', recipe.legacy_image_key
    assert_equal 'https://s3.amazonaws.com/noodles-assets/recipes/42/img/original.jpg', recipe.legacy_image_url
    assert_equal 'https://s3.amazonaws.com/noodles-assets/recipes/42/img/original.jpg', recipe.photo_url
    assert recipe.imaged?

    collection = Collection.new(
      id: 7,
      photo_file_name: 'desserts.png',
      photo_content_type: 'image/png',
      photo_file_size: 1234
    )
    assert_equal 'collections/7/photo.png', collection.legacy_image_key
    assert_equal 'https://s3.amazonaws.com/noodles-assets/collections/7/photo.png', collection.legacy_image_url
    assert_equal 'https://s3.amazonaws.com/noodles-assets/collections/7/photo.png', collection.photo_url
    assert collection.imaged?

    no_ext = Recipe.new(id: 99, img_file_name: 'photo')
    assert_equal 'recipes/99/img/original.', no_ext.legacy_image_key
    assert_equal 'https://s3.amazonaws.com/noodles-assets/recipes/99/img/original.', no_ext.legacy_image_url

    prev_bucket = ENV['AWS_S3_BUCKET']
    ENV['AWS_S3_BUCKET'] = 'noodles-staging-assets'
    assert_equal 'https://s3.amazonaws.com/noodles-staging-assets/recipes/42/img/original.jpg', recipe.legacy_image_url
  ensure
    ENV['AWS_S3_BUCKET'] = prev_bucket
  end

  test 'Active Storage attachment takes precedence over legacy Paperclip columns and remove_attached_image! clears both' do
    recipe = Recipe.create!(
      title: 'Dual Image Recipe',
      user: users(:one),
      img_file_name: 'legacy.jpg',
      img_content_type: 'image/jpeg',
      img_file_size: 2048
    )
    assert_equal 'https://s3.amazonaws.com/noodles-assets/recipes/' + recipe.id.to_s + '/img/original.jpg', recipe.image_url

    png_bytes = "\x89PNG\r\n\x1a\n\x00\x00\x00\rIHDR\x00\x00\x00\x01\x00\x00\x00\x01\x08\x06\x00\x00\x00\x1f\x15\xc4\x89\x00\x00\x00\nIDATx\x9cc\x00\x01\x00\x00\x05\x00\x01\r\n-\xb4\x00\x00\x00\x00IEND\xaeB`\x82".b
    recipe.img.attach(io: StringIO.new(png_bytes), filename: 'fresh.png', content_type: 'image/png')
    recipe.reload

    assert recipe.img.attached?
    assert recipe.imaged?
    assert recipe.image_url.start_with?('/rails/active_storage/blobs/redirect/')

    perform_enqueued_jobs do
      recipe.remove_attached_image!
    end
    recipe.reload

    assert_not recipe.img.attached?
    assert_not recipe.imaged?
    assert_nil recipe.img_file_name
    assert_nil recipe.img_content_type
    assert_nil recipe.img_file_size
    assert_nil recipe.img_updated_at
    assert_equal '', recipe.image_url
  end

  test 'storage configuration targets noodles-assets buckets and disables variant processor' do
    amazon_config = Rails.application.config_for(:storage, env: 'amazon')
    amazon_dev_config = Rails.application.config_for(:storage, env: 'amazon_dev')
    assert_equal 'S3', amazon_config[:service]
    assert_equal 'noodles-assets', amazon_config[:bucket]
    assert_equal 'S3', amazon_dev_config[:service]
    assert_equal 'noodles-assets-dev', amazon_dev_config[:bucket]
    assert_equal :disabled, ActiveStorage.variant_processor
    assert_not defined?(Paperclip)
  end

  test 'ActiveStoragePaperclipBackfill handles dry run, single-part ETag, multipart ETag, missing keys, and idempotency' do
    single_recipe = Recipe.create!(
      title: 'Single ETag Recipe',
      user: users(:one),
      img_file_name: 'pasta.jpg',
      img_content_type: 'image/jpeg',
      img_file_size: 4096
    )
    multipart_collection = Collection.create!(
      name: 'Multipart Collection',
      user: users(:one),
      photo_file_name: 'desserts.png',
      photo_content_type: 'image/png',
      photo_file_size: 8192
    )
    missing_recipe = Recipe.create!(
      title: 'Missing S3 Object',
      user: users(:one),
      img_file_name: 'missing.jpg',
      img_content_type: 'image/jpeg',
      img_file_size: 1024
    )

    md5_hex = '0123456789abcdef0123456789abcdef'
    expected_checksum = Base64.strict_encode64([md5_hex].pack('H*'))
    expected_recipe_key = "recipes/#{single_recipe.id}/img/original.jpg"
    expected_collection_key = "collections/#{multipart_collection.id}/photo.png"
    missing_key = "recipes/#{missing_recipe.id}/img/original.jpg"

    stub_service = ActiveStorage::Service::S3Service.new(
      bucket: 'noodles-assets',
      region: 'us-east-1',
      access_key_id: 'test',
      secret_access_key: 'test',
      stub_responses: {
        head_object: lambda do |context|
          case context.params[:key]
          when expected_recipe_key
            { etag: "\"#{md5_hex}\"", content_length: 4096, content_type: 'image/jpeg' }
          when expected_collection_key
            { etag: "\"#{md5_hex}-2\"", content_length: 8192, content_type: 'image/png' }
          when missing_key
            Aws::S3::Errors::NotFound.new(context, 'NotFound')
          else
            Aws::S3::Errors::NotFound.new(context, 'UnexpectedKey')
          end
        end
      }
    )

    services_registry = ActiveStorage::Blob.services
    services_hash = services_registry.instance_variable_get(:@services)
    services_hash[:stub_s3] = stub_service

    # Dry run does not persist any blobs or attachments.
    assert_no_difference ['ActiveStorage::Blob.count', 'ActiveStorage::Attachment.count'] do
      dry_stats = ActiveStoragePaperclipBackfill.new(dry_run: true, service_name: 'stub_s3', logger: nil).call
      assert_equal({ backfilled: 1, skipped_attached: 0, missing_in_s3: 1, errors: 0 }, dry_stats[:recipes])
      assert_equal({ backfilled: 1, skipped_attached: 0, missing_in_s3: 0, errors: 0 }, dry_stats[:collections])
    end

    # Live backfill creates blobs in-place without enqueuing AnalyzeJob.
    stats = nil
    assert_no_enqueued_jobs(only: ActiveStorage::AnalyzeJob) do
      stats = ActiveStoragePaperclipBackfill.new(service_name: 'stub_s3', logger: nil).call
    end
    assert_equal({ backfilled: 1, skipped_attached: 0, missing_in_s3: 1, errors: 0 }, stats[:recipes])
    assert_equal({ backfilled: 1, skipped_attached: 0, missing_in_s3: 0, errors: 0 }, stats[:collections])

    single_recipe.reload
    assert single_recipe.img.attached?
    recipe_blob = single_recipe.img.blob
    assert_equal expected_recipe_key, recipe_blob.key
    assert_equal expected_checksum, recipe_blob.checksum
    assert_not recipe_blob.composed
    assert recipe_blob.identified?
    assert recipe_blob.analyzed?
    assert_equal 'stub_s3', recipe_blob.service_name

    multipart_collection.reload
    assert multipart_collection.photo.attached?
    coll_blob = multipart_collection.photo.blob
    assert_equal expected_collection_key, coll_blob.key
    assert_nil coll_blob.checksum
    assert_equal true, coll_blob.composed
    assert coll_blob.identified?
    assert coll_blob.analyzed?

    assert_not missing_recipe.reload.img.attached?

    # Second run is idempotent and creates no duplicates.
    assert_no_difference ['ActiveStorage::Blob.count', 'ActiveStorage::Attachment.count'] do
      second_stats = ActiveStoragePaperclipBackfill.new(service_name: 'stub_s3', logger: nil).call
      assert_equal({ backfilled: 0, skipped_attached: 1, missing_in_s3: 1, errors: 0 }, second_stats[:recipes])
      assert_equal({ backfilled: 0, skipped_attached: 1, missing_in_s3: 0, errors: 0 }, second_stats[:collections])
    end
  ensure
    services_hash&.delete(:stub_s3)
  end

  test 'AWS SDK v3 SES delivery method and SES client are available' do
    assert_equal Aws::ActionMailer::SES::Mailer, ActionMailer::Base.delivery_methods[:ses]
    assert defined?(Aws::SES::Client)
  end

  test 'Zeitwerk autoloads Shareable, AttachableImage, backfill service, and Explore search scrapers' do
    assert Rails.autoloaders.zeitwerk_enabled?
    assert_equal Shareable, 'Shareable'.constantize
    assert_equal AttachableImage, 'AttachableImage'.constantize
    assert_equal ActiveStoragePaperclipBackfill, 'ActiveStoragePaperclipBackfill'.constantize
    assert_equal Explore::NytSearchScraper, 'Explore::NytSearchScraper'.constantize
    assert_equal Explore::EpicuriousSearchScraper, 'Explore::EpicuriousSearchScraper'.constantize
    assert_equal Explore::AllrecipesSearchScraper, 'Explore::AllrecipesSearchScraper'.constantize
  end
end
