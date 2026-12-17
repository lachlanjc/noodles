module Explore
  class NytSearchScraper < BaseSearchScraper
    BASE_URL = 'https://cooking.nytimes.com'.freeze
    PLACEHOLDER_IMAGE_PATTERN = /pattern/i

    protected

    def search_url(query)
      "#{BASE_URL}/search?q=#{CGI.escape(query)}&type=recipe"
    end

    def parse_results(doc)
      script = doc.at_css('script#__NEXT_DATA__')
      return [] if script.blank? || script.text.blank?

      data = JSON.parse(script.text)
      page_props = data.dig('props', 'pageProps')
      return [] unless page_props.is_a?(Hash)

      items = page_props['results'] || page_props.dig('dehydratedState', 'queries', 0, 'state', 'data', 'results')
      return [] unless items.is_a?(Array)

      items.filter_map { |item| parse_item(item) }
    end

    private

    def parse_item(item)
      return nil unless item.is_a?(Hash)
      return nil unless recipe_item?(item)

      url = absolute_url(BASE_URL, item['url'])
      title = clean_text(item['title'])
      return nil if url.blank? || title.blank?

      byline = clean_text(item.dig('contentAttribution', 'cardByline'))
      time = clean_text(item['time'])
      kicker = clean_text(item['kicker'])
      description = [byline, time, kicker].reject(&:blank?).join(' – ').truncate(164)

      image = extract_image(item)

      build_result(url: url, title: title, description: description, image: image)
    end

    def recipe_item?(item)
      item['type'] == 'recipe' || (item['type'].nil? && item['url'].to_s.start_with?('/recipes/'))
    end

    def extract_image(item)
      image_data = item['image']
      return nil unless image_data.is_a?(Hash)

      src = image_data['src'].is_a?(Hash) ? image_data['src'] : {}
      raw_image = src['card'] ||
                  src['largeCard'] ||
                  Array(image_data['crops']).find { |crop| crop.is_a?(Hash) && crop['url'].present? }&.dig('url')
      sanitize_image_url(raw_image, placeholder_pattern: PLACEHOLDER_IMAGE_PATTERN)
    end
  end
end
