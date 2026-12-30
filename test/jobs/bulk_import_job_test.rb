require 'test_helper'

class BulkImportJobTest < ActiveJob::TestCase
  include ActionMailer::TestHelper

  test 'imports recipes, emails the user, and cleans up staging directory' do
    user = users(:one)
    staged_dir = Rails.root.join('tmp', 'imports', "test-#{SecureRandom.hex(6)}")
    FileUtils.mkdir_p(staged_dir)
    staged_file = staged_dir.join('shrimp.melarecipe')
    FileUtils.cp(
      Rails.root.join('test', 'fixtures', 'files', 'bulk_imports', 'shrimp_fried_rice.melarecipe'),
      staged_file
    )

    assert_emails 1 do
      assert_difference -> { user.recipes.count }, 1 do
        BulkImportJob.perform_now(
          user_id: user.id,
          importer_key: 'mela',
          staging_dir: staged_dir.to_s,
          files: [{ 'path' => staged_file.to_s, 'filename' => 'shrimp.melarecipe' }]
        )
      end
    end

    assert_not File.exist?(staged_dir)
    email = ActionMailer::Base.deliveries.last
    assert_equal [user.email], email.to
    assert_equal 'Imported 1 recipe from Mela', email.subject
  end

  test 'cleans up staging directory even when runner raises' do
    user = users(:one)
    staged_dir = Rails.root.join('tmp', 'imports', "test-err-#{SecureRandom.hex(6)}")
    FileUtils.mkdir_p(staged_dir)

    assert_raises(BulkImports::UnknownImporterError) do
      BulkImportJob.perform_now(
        user_id: user.id,
        importer_key: 'nonexistent',
        staging_dir: staged_dir.to_s,
        files: []
      )
    end

    assert_not File.exist?(staged_dir)
  end
end
