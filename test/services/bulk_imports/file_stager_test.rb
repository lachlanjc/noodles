require 'test_helper'

class BulkImports::FileStagerTest < ActiveSupport::TestCase
  test 'stages uploaded files into unique directory and cleans up safely' do
    Dir.mktmpdir do |base|
      source_file = Tempfile.new(['upload', '.melarecipe'])
      source_file.write('{"title":"Test"}')
      source_file.rewind

      uploaded = ActionDispatch::Http::UploadedFile.new(
        tempfile: source_file,
        filename: '../../weird name (1).melarecipe',
        type: 'application/json'
      )

      staged = BulkImports::FileStager.stage([uploaded], base_dir: base)
      assert File.directory?(staged[:staging_dir])
      assert_equal 1, staged[:files].size

      entry = staged[:files].first
      assert File.exist?(entry['path'])
      assert_equal 'weird name (1).melarecipe', entry['filename']
      assert_equal '{"title":"Test"}', File.read(entry['path'])

      BulkImports::FileStager.cleanup(staged[:staging_dir], base_dir: base)
      assert_not File.exist?(staged[:staging_dir])
    ensure
      source_file&.close!
    end
  end

  test 'cleanup refuses paths outside base_dir' do
    Dir.mktmpdir do |base|
      outside_dir = Dir.mktmpdir
      BulkImports::FileStager.cleanup(outside_dir, base_dir: base)
      assert File.directory?(outside_dir)
    ensure
      FileUtils.rm_rf(outside_dir) if outside_dir
    end
  end
end
