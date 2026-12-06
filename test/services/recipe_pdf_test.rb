require 'test_helper'

class RecipePdfTest < ActiveSupport::TestCase
  test 'renders valid PDF for full recipe and minimal recipe' do
    full_pdf = RecipePdf.new(recipes(:one)).render
    assert full_pdf.start_with?('%PDF-')
    assert full_pdf.bytesize > 1000

    minimal_pdf = RecipePdf.new(recipes(:no_details)).render
    assert minimal_pdf.start_with?('%PDF-')
    assert minimal_pdf.bytesize > 1000
  end
end
