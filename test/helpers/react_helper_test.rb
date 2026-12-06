require 'test_helper'

class ReactHelperTest < ActionView::TestCase
  include ReactHelper

  test 'renders div with empty JSON props by default' do
    html = react_component('SuperHeading')
    assert_equal '<div data-react-class="SuperHeading" data-react-props="{}"></div>', html
  end

  test 'encodes props as JSON in data-react-props' do
    html = react_component('Nav', active: 'recipes', count: 3)
    assert_includes html, 'data-react-class="Nav"'
    assert_includes html, 'data-react-props='
    fragment = Nokogiri::HTML::DocumentFragment.parse(html).at_css('div')
    assert_equal 'Nav', fragment['data-react-class']
    assert_equal({ 'active' => 'recipes', 'count' => 3 }, JSON.parse(fragment['data-react-props']))
  end

  test 'supports custom tag, preserves class and data attributes, and does not mutate caller options' do
    options = { class: 'grey-3 mrs', data: { behavior: 'icon_wrap' }, tag: :span }
    html = react_component('Icon', { glyph: 'like' }, options)

    assert_equal({ class: 'grey-3 mrs', data: { behavior: 'icon_wrap' }, tag: :span }, options)

    node = Nokogiri::HTML::DocumentFragment.parse(html).at_css('span')
    assert_not_nil node
    assert_equal 'grey-3 mrs', node['class']
    assert_equal 'icon_wrap', node['data-behavior']
    assert_equal 'Icon', node['data-react-class']
    assert_equal({ 'glyph' => 'like' }, JSON.parse(node['data-react-props']))
  end
end
