require 'application_system_test_case'

class BulkImportsSystemTest < ApplicationSystemTestCase
  test 'uploading a .melarecipe file from settings submits the import job' do
    user = users(:one)
    sign_in user

    visit settings_path
    assert_selector 'h2', text: 'Import recipes'
    assert_selector 'button[data-bulk-import-trigger="mela"]', text: 'Import from Mela'

    fixture_file = Rails.root.join('test', 'fixtures', 'files', 'bulk_imports', 'shrimp_fried_rice.melarecipe')
    within('[data-bulk-import-form="mela"]') do
      find('input[data-bulk-import-input="mela"]', visible: :all).attach_file(fixture_file)
    end

    assert_current_path settings_path
    assert_selector '[data-react-class="FlashContainer"] [data-behavior="flash"]',
                    text: "Started importing from Mela. We’ll email #{user.email} when your recipes are ready.",
                    visible: :all
  end
end
