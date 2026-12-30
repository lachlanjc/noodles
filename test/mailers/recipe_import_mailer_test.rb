require 'test_helper'

class RecipeImportMailerTest < ActionMailer::TestCase
  test 'renders singular import email with import collection link' do
    user = users(:one)
    import_collection = user.collections.create!(name: 'Mela import (Dec 30, 2026)')
    result = BulkImports::Result.new(
      importer_key: 'mela',
      importer_label: 'Mela',
      imported_count: 1,
      failed_count: 0,
      failed_items: [],
      collections_created: [],
      import_collection: import_collection,
      error: nil
    )

    expected_collection_url = Rails.application.routes.url_helpers.collection_url(import_collection, host: 'getnoodl.es')

    email = RecipeImportMailer.with(user: user, result: result).completed
    assert_equal [user.email], email.to
    assert_equal 'Imported 1 recipe from Mela', email.subject
    assert_includes email.html_part.body.to_s, '1 recipe'
    assert_includes email.html_part.body.to_s, import_collection.name
    assert_includes email.html_part.body.to_s, expected_collection_url
    assert_includes email.html_part.body.to_s, 'http://getnoodl.es/recipes'
    assert_includes email.text_part.body.to_s, '1 recipe'
    assert_includes email.text_part.body.to_s, import_collection.name
    assert_includes email.text_part.body.to_s, expected_collection_url
    assert_includes email.text_part.body.to_s, 'http://getnoodl.es/recipes'
  end

  test 'renders plural import email with collections and failed items' do
    user = users(:two)
    import_collection = user.collections.create!(name: 'Mela import (Dec 30, 2026)')
    result = BulkImports::Result.new(
      importer_key: 'mela',
      importer_label: 'Mela',
      imported_count: 4,
      failed_count: 1,
      failed_items: [{ title: 'Broken.melarecipe', error: 'Invalid JSON in Mela recipe.' }],
      collections_created: ['Quick Dinners'],
      import_collection: import_collection,
      error: nil
    )

    email = RecipeImportMailer.with(user: user, result: result).completed
    assert_equal 'Imported 4 recipes from Mela', email.subject
    assert_includes email.html_part.body.to_s, '4 recipes'
    assert_includes email.html_part.body.to_s, import_collection.name
    assert_includes email.html_part.body.to_s, 'Also created'
    assert_includes email.html_part.body.to_s, 'Quick Dinners'
    assert_includes email.html_part.body.to_s, 'Broken.melarecipe'
    assert_includes email.text_part.body.to_s, import_collection.name
    assert_includes email.text_part.body.to_s, 'Quick Dinners'
    assert_includes email.text_part.body.to_s, 'Broken.melarecipe'
  end

  test 'renders zero-imported email' do
    user = users(:one)
    result = BulkImports::Result.new(
      importer_key: 'mela',
      importer_label: 'Mela',
      imported_count: 0,
      failed_count: 1,
      failed_items: [{ title: 'bad.melarecipe', error: 'Invalid JSON' }],
      collections_created: [],
      import_collection: nil,
      error: nil
    )

    email = RecipeImportMailer.with(user: user, result: result).completed
    assert_equal 'Your Mela import finished', email.subject
    assert_includes email.html_part.body.to_s, 'no recipes could be imported'
    assert_includes email.text_part.body.to_s, 'no recipes could be imported'
  end
end
