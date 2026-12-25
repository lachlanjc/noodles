module Explore
  class EpicuriousSearchScraper < CondeNastSearchScraper
    HOST = 'www.epicurious.com'.freeze
    RECIPE_PATH_PATTERN = %r{\A/recipes?/}i
  end
end
