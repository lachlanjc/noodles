module ExploreHelper
  include ScrapingHelper

  EXPLORE_SOURCES = {
    'epicurious' => { name: 'Epicurious', scraper: Explore::EpicuriousSearchScraper },
    'bon_appetit' => { name: 'Bon Appétit', scraper: Explore::BonAppetitSearchScraper },
    'nyt' => { name: 'NYT Cooking', scraper: Explore::NytSearchScraper }
  }.freeze

  def find_explore_results(src, q)
    source = EXPLORE_SOURCES[src.to_s]
    return [] if source.nil?

    source[:scraper].new.scrape(q.to_s.squish)
  end

  def prepare_explore_preview(recipe_data)
    return nil if recipe_data.blank?

    Recipe.new(
      title: recipe_data[:title],
      description: recipe_data[:description].to_s.squish,
      ingredients: process_recipe_ingredients(recipe_data[:ingredients]).to_s,
      instructions: process_recipe_instructions(recipe_data[:instructions]).to_s,
      source: recipe_data[:source].to_s,
      author: recipe_data[:author].to_s,
      serves: recipe_data[:serves].to_s,
      notes: recipe_data[:notes].to_s
    )
  end
end
