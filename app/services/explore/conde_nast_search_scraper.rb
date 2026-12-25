module Explore
  class CondeNastSearchScraper < BaseSearchScraper
    PLACEHOLDER_IMAGE_PATTERN = /Epi_Placeholder_Image|Null(?:%20|\s)Recipe/i
    NON_RECIPE_PATH_PATTERN = %r{/(?:gallery|slideshow|story|article)/}i

    protected

    def search_url(query)
      "https://#{self.class::HOST}/search?q=#{CGI.escape(query)}&content=recipe"
    end

    def parse_results(doc)
      state = extract_preloaded_state(doc)
      return [] unless state.is_a?(Hash)

      search = state.dig('transformed', 'search')
      return [] unless search.is_a?(Hash) && search['isEmptyResult'] != true

      flatten_items(search['items']).filter_map { |item| parse_item(item) }
    end

    private

    def extract_preloaded_state(doc)
      script = doc.css('script').find { |node| node.text.include?('window.__PRELOADED_STATE__') }
      return nil unless script

      text = script.text
      marker_idx = text.index('window.__PRELOADED_STATE__')
      eq_idx = text.index('=', marker_idx)
      return nil unless eq_idx

      start_idx = text.index('{', eq_idx)
      return nil unless start_idx

      end_idx = text.rindex('}')
      if end_idx && end_idx > start_idx
        begin
          return JSON.parse(text[start_idx..end_idx])
        rescue JSON::ParserError
          # Fall back to string-aware balanced-brace scan
        end
      end

      extract_balanced_json(text, start_idx)
    end

    def extract_balanced_json(text, start_idx)
      depth = 0
      in_string = false
      escaped = false

      (start_idx...text.length).each do |idx|
        char = text[idx]
        if in_string
          if escaped
            escaped = false
          elsif char == '\\'
            escaped = true
          elsif char == '"'
            in_string = false
          end
        else
          case char
          when '"'
            in_string = true
          when '{'
            depth += 1
          when '}'
            depth -= 1
            return JSON.parse(text[start_idx..idx]) if depth.zero?
          end
        end
      end

      raise JSON::ParserError, 'Unterminated __PRELOADED_STATE__ JSON object'
    end

    def flatten_items(raw_items)
      Array(raw_items).flat_map do |entry|
        next [] unless entry.is_a?(Hash)

        if entry['items'].is_a?(Array)
          entry['contentType'] == 'recipe' ? entry['items'] : []
        else
          [entry]
        end
      end
    end

    def parse_item(item)
      return nil unless item.is_a?(Hash)
      return nil unless item['contentType'] == 'recipe'

      raw_url = item['url'].to_s.strip
      return nil if raw_url.blank?

      path = URI.parse(raw_url).path.to_s
      return nil unless path.match?(self.class::RECIPE_PATH_PATTERN)
      return nil if path.match?(NON_RECIPE_PATH_PATTERN)

      url = absolute_url("https://#{self.class::HOST}", raw_url)
      title = clean_text(item['dangerousHed'] || item['hed'])
      return nil if url.blank? || title.blank?

      description = extract_description(item)
      image = extract_image(item)

      build_result(url: url, title: title, description: description, image: image)
    rescue URI::InvalidURIError
      nil
    end

    def extract_description(item)
      dek = clean_text(item['dangerousDek'] || item['dek']).truncate(164)
      return dek if dek.present?

      authors = Array(item.dig('contributors', 'author', 'items'))
                .filter_map { |author| clean_text(author['name']).presence if author.is_a?(Hash) }
      authors.join(', ').truncate(164)
    end

    def extract_image(item)
      sources = item.dig('image', 'sources')
      return nil unless sources.is_a?(Hash)

      raw_image = sources.dig('md', 'url') ||
                  sources.dig('lg', 'url') ||
                  sources.dig('sm', 'url') ||
                  sources.dig('xl', 'url')
      sanitize_image_url(raw_image, placeholder_pattern: PLACEHOLDER_IMAGE_PATTERN)
    end
  end
end
