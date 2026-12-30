require 'test_helper'

class BulkImports::RunnerTest < ActiveSupport::TestCase
  def fixture_path(name)
    Rails.root.join('test', 'fixtures', 'files', 'bulk_imports', name).to_s
  end

  test 'imports recipes, attaches images, creates per-import collection and category collections, and isolates failures' do
    user = users(:two)
    existing_collection = user.collections.create!(name: 'quick dinners')

    result = nil
    assert_difference -> { user.recipes.count }, 2 do
      assert_difference -> { user.collections.count }, 2 do
        result = BulkImports::Runner.new(
          user: user,
          importer_key: 'mela',
          files: [
            { path: fixture_path('shrimp_fried_rice.melarecipe'), filename: 'shrimp.melarecipe' },
            { path: fixture_path('smashed_chickpeas.melarecipe'), filename: 'chickpeas.melarecipe' },
            { path: fixture_path('invalid.melarecipe'), filename: 'invalid.melarecipe' }
          ]
        ).call
      end
    end

    assert result.success?
    assert_equal 'mela', result.importer_key
    assert_equal 'Mela', result.importer_label
    assert_equal 2, result.imported_count
    assert_equal 1, result.failed_count
    assert_equal ['Vegetarian'], result.collections_created
    assert_equal 'invalid.melarecipe', result.failed_items.first[:title]

    import_collection = result.import_collection
    assert_not_nil import_collection
    assert_match(/\AMela import \(.+\)\z/, import_collection.name)

    shrimp = user.recipes.find_by!(title: 'Shrimp Fried Rice')
    chickpeas = user.recipes.find_by!(title: 'Mediterranean Smashed Chickpeas')
    assert_includes shrimp.collections, import_collection.id.to_s
    assert_includes chickpeas.collections, import_collection.id.to_s
    assert_equal [shrimp.id, chickpeas.id].sort, import_collection.recipes.map(&:id).sort

    assert chickpeas.imaged?
    assert chickpeas.favorite?
    assert_equal 'image/png', chickpeas.img_content_type
    assert_includes chickpeas.collections, existing_collection.id.to_s
    vegetarian = user.collections.find_by!(name: 'Vegetarian')
    assert_includes chickpeas.collections, vegetarian.id.to_s
  end

  test 'creates distinct disambiguated import collections for consecutive imports' do
    user = users(:two)

    first_result = BulkImports::Runner.new(
      user: user,
      importer_key: 'mela',
      files: [{ path: fixture_path('shrimp_fried_rice.melarecipe'), filename: 'shrimp.melarecipe' }]
    ).call

    second_result = BulkImports::Runner.new(
      user: user,
      importer_key: 'mela',
      files: [{ path: fixture_path('smashed_chickpeas.melarecipe'), filename: 'chickpeas.melarecipe' }]
    ).call

    assert_not_equal first_result.import_collection.id, second_result.import_collection.id
    assert_equal "#{first_result.import_collection.name} 2", second_result.import_collection.name
    assert_equal ['Shrimp Fried Rice'], first_result.import_collection.recipes.map(&:title)
    assert_equal ['Mediterranean Smashed Chickpeas'], second_result.import_collection.recipes.map(&:title)
  end

  test 'does not create an import collection when zero recipes succeed' do
    user = users(:two)

    result = nil
    assert_no_difference -> { user.collections.count } do
      result = BulkImports::Runner.new(
        user: user,
        importer_key: 'mela',
        files: [{ path: fixture_path('invalid.melarecipe'), filename: 'invalid.melarecipe' }]
      ).call
    end

    assert_equal 0, result.imported_count
    assert_equal 1, result.failed_count
    assert_nil result.import_collection
  end

  test 'falls back to saving recipe without image if image attachment validation fails' do
    user = users(:one)
    Dir.mktmpdir do |dir|
      oversized_png = "\x89PNG\r\n\x1a\n".b + ('0'.b * 6.megabytes)
      file_path = File.join(dir, 'big.melarecipe')
      File.write(file_path, {
        title: 'Big Photo Soup',
        ingredients: '1 cup water',
        instructions: 'Boil.',
        images: [Base64.strict_encode64(oversized_png)]
      }.to_json)

      result = BulkImports::Runner.new(
        user: user,
        importer_key: 'mela',
        files: [{ path: file_path, filename: 'big.melarecipe' }]
      ).call

      assert_equal 1, result.imported_count
      assert_equal 0, result.failed_count
      assert_not_nil result.import_collection

      recipe = user.recipes.find_by!(title: 'Big Photo Soup')
      assert_not recipe.imaged?
      assert_includes recipe.collections, result.import_collection.id.to_s
    end
  end
end
