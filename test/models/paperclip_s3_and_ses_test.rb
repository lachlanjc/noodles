require 'test_helper'

class PaperclipS3AndSesTest < ActiveSupport::TestCase
  test 'kt-paperclip preserves existing S3 URL and path templates for Recipe and Collection' do
    recipe = Recipe.new(
      id: 42,
      img_file_name: 'pasta.jpg',
      img_content_type: 'image/jpeg',
      img_file_size: 1234,
      img_updated_at: Time.utc(2020, 1, 1)
    )
    recipe_options = Recipe.attachment_definitions[:img].merge(
      storage: :s3,
      bucket: 'noodles-assets',
      s3_region: 'us-east-1',
      s3_credentials: { access_key_id: 'test', secret_access_key: 'test' }
    )
    recipe_attachment = Paperclip::Attachment.new(:img, recipe, recipe_options)
    assert_equal 'recipes/42/img/original.jpg', recipe_attachment.path
    assert recipe_attachment.url.start_with?('//s3.amazonaws.com/noodles-assets/recipes/42/img/original.jpg'),
           "Unexpected Recipe S3 URL: #{recipe_attachment.url}"

    collection = Collection.new(
      id: 7,
      photo_file_name: 'desserts.png',
      photo_content_type: 'image/png',
      photo_file_size: 1234,
      photo_updated_at: Time.utc(2020, 1, 1)
    )
    collection_options = Collection.attachment_definitions[:photo].merge(
      storage: :s3,
      bucket: 'noodles-assets',
      s3_region: 'us-east-1',
      s3_credentials: { access_key_id: 'test', secret_access_key: 'test' }
    )
    collection_attachment = Paperclip::Attachment.new(:photo, collection, collection_options)
    assert_equal 'collections/7/photo.png', collection_attachment.path
    assert collection_attachment.url.start_with?('//s3.amazonaws.com/noodles-assets/collections/7/photo.png'),
           "Unexpected Collection S3 URL: #{collection_attachment.url}"
  end

  test 'AWS SDK v3 SES delivery method and SES client are available' do
    assert_equal Aws::ActionMailer::SES::Mailer, ActionMailer::Base.delivery_methods[:ses]
    assert defined?(Aws::SES::Client)
  end

  test 'Zeitwerk autoloads Shareable and Explore search scrapers' do
    assert Rails.autoloaders.zeitwerk_enabled?
    assert_equal Shareable, 'Shareable'.constantize
    assert_equal Explore::HttpClient, 'Explore::HttpClient'.constantize
    assert_equal Explore::RecipeScraper, 'Explore::RecipeScraper'.constantize
    assert_equal Explore::NytSearchScraper, 'Explore::NytSearchScraper'.constantize
    assert_equal Explore::EpicuriousSearchScraper, 'Explore::EpicuriousSearchScraper'.constantize
    assert_equal Explore::BonAppetitSearchScraper, 'Explore::BonAppetitSearchScraper'.constantize
  end
end
