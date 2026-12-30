require 'test_helper'

class BulkImports::RegistryTest < ActiveSupport::TestCase
  test 'lists MelaImporter with expected metadata' do
    importers = BulkImports::Registry.all
    assert_includes importers, BulkImports::MelaImporter

    mela = BulkImports::Registry.find('MELA')
    assert_equal BulkImports::MelaImporter, mela
    assert_equal 'mela', mela.key
    assert_equal 'Mela', mela.label
    assert_equal 'Import from Mela', mela.button_label
    assert_equal %w[.melarecipe .melarecipes], mela.accepted_extensions
    assert_equal '.melarecipe,.melarecipes', mela.accept_attribute
    assert mela.accepts_filename?('Recipes.melarecipes')
    assert mela.accepts_filename?('2-Shrimp.MELARECIPE')
    assert_not mela.accepts_filename?('recipes.json')
  end

  test 'find returns nil and fetch raises UnknownImporterError for unknown keys' do
    assert_nil BulkImports::Registry.find('unknown')
    assert_not BulkImports::Registry.supported?('unknown')

    assert_raises(BulkImports::UnknownImporterError) do
      BulkImports::Registry.fetch('unknown')
    end
  end
end
