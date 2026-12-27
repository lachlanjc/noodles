require 'test_helper'

class ApplicationHelperTest < ActionView::TestCase
  include ApplicationHelper
  include SvgHelper

=begin
  test 'modal close' do
    assert_not_nil modal_close
  end

  test 'modal header' do
    assert_not_nil modal_header('hello')
  end
=end

  test 'backlink' do
    assert_match 'running tests', backlink('running tests', root_url)
  end

  test 'making a schema' do
    assert_not_nil make_schema
    html = make_schema(name: '</script><script>alert(1)</script>')
    assert_not_includes html, '</script><script>'
    assert_includes html, '\u003c/script\u003e'
  end

  test 'org schema' do
    schema = org_schema
    assert_equal 'https://schema.org', schema[:'@context']
    assert_equal 'Organization', schema[:'@type']
    assert_not org_schema(include_context: false).key?(:'@context')
  end
end
