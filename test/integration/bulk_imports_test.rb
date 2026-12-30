require 'test_helper'
require 'zip'

class BulkImportsTest < ActionDispatch::IntegrationTest
  include ActiveJob::TestHelper
  include ActionMailer::TestHelper
  include Devise::Test::IntegrationHelpers

  def fixture_path(name)
    Rails.root.join('test', 'fixtures', 'files', 'bulk_imports', name)
  end

  test 'requires sign in' do
    post bulk_imports_path(importer: 'mela')
    assert_redirected_to new_user_registration_path
  end

  test 'settings page shows import recipes section and Mela button' do
    sign_in users(:one)
    get settings_path
    assert_response :success
    assert_includes response.body, 'Import recipes'
    assert_includes response.body, 'Import from Mela'
    assert_includes response.body, '.melarecipe,.melarecipes'
  end

  test 'uploading .melarecipe enqueues BulkImportJob and emails user when performed' do
    user = users(:one)
    sign_in user

    upload = Rack::Test::UploadedFile.new(
      fixture_path('shrimp_fried_rice.melarecipe'),
      'application/json',
      false,
      original_filename: '2-Shrimp Fried Rice.melarecipe'
    )

    assert_enqueued_with(job: BulkImportJob) do
      post bulk_imports_path(importer: 'mela'), params: { files: [upload] }
    end

    assert_redirected_to settings_path
    assert_includes flash[:success], "Started importing from Mela. We’ll email #{user.email}"

    assert_emails 1 do
      assert_difference -> { user.recipes.count }, 1 do
        perform_enqueued_jobs
      end
    end

    email = ActionMailer::Base.deliveries.last
    assert_equal [user.email], email.to
    assert_equal 'Imported 1 recipe from Mela', email.subject
  end

  test 'uploading .melarecipes bundle imports multiple recipes and emails count' do
    user = users(:two)
    sign_in user

    Dir.mktmpdir do |dir|
      zip_path = File.join(dir, 'Recipes.melarecipes')
      Zip::File.open(zip_path, create: true) do |zipfile|
        zipfile.get_output_stream('1-Shrimp.melarecipe') do |f|
          f.write(File.read(fixture_path('shrimp_fried_rice.melarecipe')))
        end
        zipfile.get_output_stream('2-Chickpeas.melarecipe') do |f|
          f.write(File.read(fixture_path('smashed_chickpeas.melarecipe')))
        end
      end

      upload = Rack::Test::UploadedFile.new(zip_path, 'application/zip', true, original_filename: 'Recipes.melarecipes')

      assert_emails 1 do
        assert_difference -> { user.recipes.count }, 2 do
          perform_enqueued_jobs do
            post bulk_imports_path(importer: 'mela'), params: { files: [upload] }
          end
        end
      end

      email = ActionMailer::Base.deliveries.last
      assert_equal 'Imported 2 recipes from Mela', email.subject

      import_collection = user.collections.find { |c| c.name.start_with?('Mela import (') }
      assert_not_nil import_collection
      assert_equal ['Mediterranean Smashed Chickpeas', 'Shrimp Fried Rice'],
                   import_collection.recipes.map(&:title).sort
      assert_includes email.html_part.body.to_s, import_collection.name
    end
  end

  test 'rejects missing file, empty file, wrong extension, and unknown importer' do
    sign_in users(:one)

    post bulk_imports_path(importer: 'unknown')
    assert_redirected_to settings_path
    assert_equal 'Unknown import source.', flash[:danger]

    post bulk_imports_path(importer: 'mela')
    assert_redirected_to settings_path
    assert_equal 'Please choose a file to import.', flash[:danger]

    Tempfile.create(['wrong', '.txt']) do |tmp|
      tmp.write('hello')
      tmp.rewind
      bad_upload = Rack::Test::UploadedFile.new(tmp.path, 'text/plain', false, original_filename: 'notes.txt')
      post bulk_imports_path(importer: 'mela'), params: { files: [bad_upload] }
      assert_redirected_to settings_path
      assert_equal 'Please select a .melarecipe or .melarecipes file.', flash[:danger]
    end

    Tempfile.create(['empty', '.melarecipe']) do |tmp|
      empty_upload = Rack::Test::UploadedFile.new(tmp.path, 'application/json', false, original_filename: 'empty.melarecipe')
      post bulk_imports_path(importer: 'mela'), params: { files: [empty_upload] }
      assert_redirected_to settings_path
      assert_equal 'The selected file is empty.', flash[:danger]
    end
  end
end
