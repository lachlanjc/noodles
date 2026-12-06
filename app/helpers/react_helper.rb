module ReactHelper
  def react_component(component_name, props = {}, options = {})
    html_options = options.dup
    tag_name = html_options.delete(:tag) || :div
    data = {
      data: {
        'react-class' => component_name,
        'react-props' => props.to_json
      }
    }
    content_tag(tag_name, nil, html_options.deep_merge(data))
  end
end
