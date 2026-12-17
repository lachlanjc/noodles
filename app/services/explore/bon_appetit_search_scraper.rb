module Explore
  class BonAppetitSearchScraper < CondeNastSearchScraper
    HOST = 'www.bonappetit.com'.freeze
    RECIPE_PATH_PATTERN = %r{\A/recipes?/}i
  end
end
