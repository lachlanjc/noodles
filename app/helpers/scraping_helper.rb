require 'uri'

# Provide all services related to scraping the web for a recipe.
module ScrapingHelper
  include RecipesHelper

  def master_scrape(url)
    Explore::RecipeScraper.new.scrape(url)
  end

  # Create a Recipe with provided data
  def create_recipe(recipe_data, url_source)
    Recipe.create(
      user_id: current_user.id,
      title: recipe_data[:title],
      description: recipe_data[:description],
      ingredients: process_recipe_ingredients(recipe_data[:ingredients]),
      instructions: process_recipe_instructions(recipe_data[:instructions]),
      source: url_source,
      author: recipe_data[:author].to_s.squish,
      serves: recipe_data[:serves].to_s.squish,
      notes: recipe_data[:notes].to_s.squish,
      favorite: false
    )
  end

  # Fully process recipe ingredients
  def process_recipe_ingredients(ingredients)
    return if ingredients.blank?

    cleaned = clean_ingredients(ingredients)
    write_ingredients_to_list(cleaned)
  end

  # Remove inconsistencies in ingredient formatting
  def clean_ingredients(ingredients)
    list = ingredients.is_a?(String) ? ingredients.split(/\s\s+|\r?\n+/) : Array(ingredients)
    list.filter_map do |item|
      cleaned = item.to_s.gsub(/\A\s*[-*•]\s*/, '').squish
      cleaned if cleaned.length >= 3
    end
  end

  # Write a list of ingredients
  def write_ingredients_to_list(ingredients)
    ingredients.map { |item| "#{item}\n" }.join.strip
  end

  # Fully process recipe instructions
  def process_recipe_instructions(instructions)
    return '' if instructions.blank?

    steps = clean_instructions(instructions)
    form_markdown_for_instructions(steps).chomp
  end

  # Remove inconsistencies in instruction formatting
  def clean_instructions(steps)
    list = steps.is_a?(String) ? steps.split(/\r?\n+/) : Array(steps)
    list.filter_map do |step|
      cleaned = step.to_s.squish
      next if cleaned.length < 3 || cleaned.match?(/\Apreparation:?\z/i)

      cleaned = cleaned.sub(/\A(?:step\s*)?\d+[.)]\s+/i, '').squish
      cleaned if cleaned.length >= 3
    end
  end

  # Generate Markdown based on instructions
  def form_markdown_for_instructions(instructions)
    instructions.each_with_index.map do |step, id|
      "#{id + 1}. #{step.to_s.squish}\n"
    end.join.strip
  end

  protected

  def find_domain(url)
    URI(url).host.to_s.match(/[^.]+\.[^.]+\z/).to_s
  rescue URI::InvalidURIError
    ''
  end

  def find_domain_name(url)
    find_domain(url).sub(/\.[^.]+\z/, '')
  end

  def find_path(url)
    URI(url).path.to_s
  rescue URI::InvalidURIError
    ''
  end
end
