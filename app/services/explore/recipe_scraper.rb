require 'json'
require 'set'

module Explore
  class RecipeScraper
    def initialize(http_client: HttpClient.new)
      @http_client = http_client
    end

    def scrape(url)
      return nil unless HttpClient.valid_http_url?(url)

      html = @http_client.get(url)
      doc = Nokogiri::HTML(html)
      parsed = extract_from_json_ld(doc) || extract_from_html(html, doc)
      return nil if parsed.nil? || parsed[:title].blank?

      {
        title: parsed[:title].truncate(254),
        description: parsed[:description].to_s,
        ingredients: parsed[:ingredients],
        instructions: parsed[:instructions],
        serves: parsed[:serves].to_s,
        author: parsed[:author].to_s,
        notes: parsed[:notes].to_s,
        source: url.to_s.strip
      }
    rescue HttpClient::Error => e
      if defined?(Rails) && Rails.logger
        Rails.logger.warn("[#{self.class.name}] #{e.class}: #{e.message}")
      end
      nil
    end

    private

    def extract_from_json_ld(doc)
      doc.css('script[type*="application/ld+json"]').each do |script|
        raw = script.text.to_s.strip
        next if raw.blank?

        raw = raw.sub(/\A<!--\s*/, '').sub(/\s*-->\z/, '').strip
        data = begin
          JSON.parse(raw)
        rescue JSON::ParserError
          nil
        end
        next if data.nil?

        graph_index = {}
        index_graph_nodes(data, graph_index)

        recipe_node = find_recipe_node(data)
        next unless recipe_node

        title = clean_text(recipe_node['name'])
        next if title.blank?

        return {
          title: title,
          description: clean_text(recipe_node['description']),
          ingredients: extract_ingredients(recipe_node['recipeIngredient'] || recipe_node['ingredients']),
          instructions: extract_instructions(recipe_node['recipeInstructions']),
          serves: extract_yield(recipe_node['recipeYield']),
          author: extract_author(recipe_node['author'], graph_index),
          notes: ''
        }
      end

      nil
    end

    def index_graph_nodes(obj, index)
      case obj
      when Array
        obj.each { |item| index_graph_nodes(item, index) }
      when Hash
        node_id = obj['@id']
        if node_id.is_a?(String) && node_id.present?
          existing = index[node_id]
          if existing.nil? || (obj.keys - ['@id']).size > (existing.keys - ['@id']).size
            index[node_id] = obj
          end
        end
        obj.each_value { |value| index_graph_nodes(value, index) }
      end
    end

    def find_recipe_node(obj)
      case obj
      when Array
        obj.each do |item|
          found = find_recipe_node(item)
          return found if found
        end
        nil
      when Hash
        return obj if recipe_type?(obj['@type'])

        %w[@graph mainEntity mainEntityOfPage].each do |priority_key|
          next unless obj.key?(priority_key)

          found = find_recipe_node(obj[priority_key])
          return found if found
        end

        obj.each do |key, value|
          next if %w[@graph mainEntity mainEntityOfPage].include?(key)
          next unless value.is_a?(Hash) || value.is_a?(Array)

          found = find_recipe_node(value)
          return found if found
        end
        nil
      end
    end

    def recipe_type?(type)
      Array(type).any? do |entry|
        normalized = entry.to_s.downcase
        normalized == 'recipe' || normalized.end_with?('/recipe', ':recipe')
      end
    end

    def extract_ingredients(raw)
      items = raw.is_a?(String) ? raw.split(/\r?\n+/) : Array(raw)
      items.filter_map { |item| clean_text(item).presence }
    end

    def extract_instructions(raw)
      case raw
      when String
        raw.split(/\r?\n+/).filter_map { |line| clean_text(line).presence }
      when Array
        raw.flat_map { |item| extract_instructions(item) }
      when Hash
        if raw['itemListElement'].present?
          nested = extract_instructions(raw['itemListElement'])
          return nested if nested.any?
        end
        text = clean_text(raw['text'] || raw['name'])
        text.present? ? [text] : []
      else
        []
      end
    end

    def extract_yield(raw)
      candidate = if raw.is_a?(Array)
                    cleaned = raw.filter_map { |entry| clean_text(entry).presence }
                    cleaned.find { |entry| entry.match?(/[a-z]/i) } || cleaned.first.to_s
                  else
                    clean_text(raw)
                  end
      return '' if candidate.blank?

      text = candidate.sub(/\A(?:makes|servings:?)\s+/i, '').strip
      text = text.sub(/\s+servings\z/i, '').strip if text.match?(/\bserves\b/i)
      text.sub(/\A([a-z])/) { ::Regexp.last_match(1).upcase }
    end

    def extract_author(raw, graph_index)
      extract_author_names(raw, graph_index).uniq.join(', ')
    end

    def extract_author_names(raw, graph_index, seen = Set.new)
      case raw
      when String
        text = clean_text(raw)
        text.present? ? [text] : []
      when Array
        raw.flat_map { |item| extract_author_names(item, graph_index, seen) }
      when Hash
        if raw['name'].present?
          text = clean_text(raw['name'])
          return text.present? ? [text] : []
        end

        ref_id = raw['@id']
        if ref_id.is_a?(String) && ref_id.present? && !seen.include?(ref_id) && graph_index[ref_id]
          seen.add(ref_id)
          return extract_author_names(graph_index[ref_id], graph_index, seen)
        end

        []
      else
        []
      end
    end

    def extract_from_html(html, doc)
      data = begin
        Hangry.parse(html)
      rescue StandardError
        nil
      end

      title = clean_text(data&.name)
      return nil if title.blank?

      ingredients = extract_ingredients(data&.ingredients)
      if ingredients.blank?
        ingredients = doc.css('.wprm-recipe-ingredient, .wprm-recipe-ingredient-group li, [itemprop="recipeIngredient"], [itemprop="ingredients"]')
                         .filter_map { |node| clean_text(node.text).presence }
      end

      instructions = extract_instructions(data&.instructions)
      if instructions.blank?
        instructions = extract_fallback_instructions(doc)
      end

      return nil if ingredients.blank? && instructions.blank?

      {
        title: title,
        description: clean_text(data&.description),
        ingredients: ingredients,
        instructions: instructions,
        serves: extract_yield(data&.yield),
        author: clean_text(data&.author),
        notes: ''
      }
    end

    def extract_fallback_instructions(doc)
      if doc.css('.wprm-recipe-instruction-text').any?
        doc.css('.wprm-recipe-instruction-text').filter_map { |node| clean_text(node.text).presence }
      elsif doc.css('[itemprop="recipeInstructions"] li').any?
        doc.css('[itemprop="recipeInstructions"] li').filter_map { |node| clean_text(node.text).presence }
      else
        doc.css('[itemprop="recipeInstructions"]').flat_map do |node|
          node.text.to_s.split(/\r?\n+/).filter_map { |line| clean_text(line).presence }
        end
      end
    end

    def clean_text(str)
      return '' if str.blank?

      Nokogiri::HTML::DocumentFragment.parse(str.to_s).text.gsub("\u00A0", ' ').squish
    end
  end
end
