require 'test_helper'
require 'zip'

class BulkImports::MelaImporterTest < ActiveSupport::TestCase
  def fixture_path(name)
    Rails.root.join('test', 'fixtures', 'files', 'bulk_imports', name).to_s
  end

  test 'parses a single .melarecipe file without image' do
    importer = BulkImports::MelaImporter.new(
      files: [{ path: fixture_path('shrimp_fried_rice.melarecipe'), filename: '2-Shrimp Fried Rice.melarecipe' }]
    )

    entries = importer.each_recipe.to_a
    assert_equal 1, entries.size
    entry = entries.first
    assert entry.ok?

    recipe = entry.recipe
    assert_equal 'Shrimp Fried Rice', recipe.title
    assert_equal 'Throughout Asia, fried rice is a standard dish.', recipe.description
    assert_includes recipe.ingredients, '4 cups cold, cooked rice, preferably chilled'
    assert_equal "1. Crumble the rice with your fingers.\n2. Heat a large skillet over medium-high heat.", recipe.instructions
    assert_equal 'Easy Vietnamese', recipe.source
    assert_equal '4', recipe.serves
    assert_equal false, recipe.favorite
    assert_equal [], recipe.collections
    assert_nil recipe.image
    assert_equal Time.at(667_199_869.937102 + BulkImports::MelaImporter::APPLE_EPOCH_OFFSET).utc, recipe.created_at
  end

  test 'parses a single .melarecipe file with base64 image, headings, notes, and categories' do
    importer = BulkImports::MelaImporter.new(
      files: [{ path: fixture_path('smashed_chickpeas.melarecipe'), filename: 'smashed_chickpeas.melarecipe' }]
    )

    entry = importer.each_recipe.first
    assert entry.ok?

    recipe = entry.recipe
    assert_equal 'Mediterranean Smashed Chickpeas', recipe.title
    assert_equal "# Base\n4 cups chickpeas\n2 tablespoons lemon juice", recipe.ingredients
    assert_equal "# Prep\n1. Warm the chickpeas.\n2. Mash half the beans.", recipe.instructions
    assert_equal "Serve with pita.\n\nPrep: 10min · Cook: 15min · Total: 25min", recipe.notes
    assert_equal 'https://example.com/chickpeas', recipe.source
    assert_equal true, recipe.favorite
    assert_equal ['Quick Dinners', 'Vegetarian'], recipe.collections

    assert_not_nil recipe.image
    assert_equal 'image/png', recipe.image.content_type
    assert_equal 'mediterranean-smashed-chickpeas.png', recipe.image.filename
    assert recipe.image.bytes.start_with?("\x89PNG".b)
  end

  test 'streams a .melarecipes zip archive, skipping __MACOSX and reporting invalid entries' do
    Dir.mktmpdir do |dir|
      zip_path = File.join(dir, 'Recipes.melarecipes')
      Zip::File.open(zip_path, create: true) do |zipfile|
        zipfile.get_output_stream('__MACOSX/._1-Shrimp.melarecipe') { |f| f.write('junk') }
        zipfile.get_output_stream('.DS_Store') { |f| f.write('junk') }
        zipfile.get_output_stream('notes.txt') { |f| f.write('ignore') }
        zipfile.get_output_stream('1-Shrimp Fried Rice.melarecipe') do |f|
          f.write(File.read(fixture_path('shrimp_fried_rice.melarecipe')))
        end
        zipfile.get_output_stream('2-Broken.melarecipe') do |f|
          f.write(File.read(fixture_path('invalid.melarecipe')))
        end
        zipfile.get_output_stream('subfolder/3-Chickpeas.melarecipe') do |f|
          f.write(File.read(fixture_path('smashed_chickpeas.melarecipe')))
        end
      end

      importer = BulkImports::MelaImporter.new(
        files: [{ path: zip_path, filename: 'Recipes.melarecipes' }]
      )
      entries = importer.each_recipe.to_a

      assert_equal 3, entries.size
      assert_equal 2, entries.count(&:ok?)
      assert_equal 1, entries.count { |e| !e.ok? }

      broken = entries.find { |e| !e.ok? }
      assert_equal '2-Broken.melarecipe', broken.source_name
      assert_includes broken.error, 'Invalid JSON'
    end
  end

  test 'reports failure for corrupt .melarecipes archive' do
    Dir.mktmpdir do |dir|
      bad_zip = File.join(dir, 'Broken.melarecipes')
      File.write(bad_zip, 'not a zip archive')

      importer = BulkImports::MelaImporter.new(
        files: [{ path: bad_zip, filename: 'Broken.melarecipes' }]
      )
      entries = importer.each_recipe.to_a
      assert_equal 1, entries.size
      assert_not entries.first.ok?
      assert_includes entries.first.error, 'Could not read Mela archive'
    end
  end
end
