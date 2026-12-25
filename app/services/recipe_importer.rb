# frozen_string_literal: true

require 'uri'

class RecipeImporter
  include ScrapingHelper

  NOODLES_HOST_PATTERN = /\A(?:www\.)?getnoodl\.es\z/i

  Result = Data.define(:recipe, :source_recipe, :status, :error, :domain) do
    def success?
      recipe.present?
    end
  end

  def self.valid_url?(url)
    uri = URI.parse(url.to_s.strip)
    uri.is_a?(URI::HTTP) || uri.is_a?(URI::HTTPS)
  rescue URI::InvalidURIError
    false
  end

  def initialize(user:, url:)
    @current_user = user
    @url = url.to_s.strip
  end

  def call
    unless self.class.valid_url?(@url)
      return Result.new(recipe: nil, source_recipe: nil, status: :invalid_url,
                        error: 'URL must be a valid http or https URL', domain: nil)
    end

    uri = URI.parse(@url)
    if shared_noodles_uri?(uri)
      import_shared_recipe(uri)
    else
      import_web_recipe
    end
  end

  private

  attr_reader :current_user

  def shared_noodles_uri?(uri)
    uri.host.to_s.match?(NOODLES_HOST_PATTERN) && uri.path.to_s.start_with?('/s/')
  end

  def import_shared_recipe(uri)
    shared_id = uri.path.delete_prefix('/s/').split('/').first
    source_recipe = Recipe.find_by(shared_id: shared_id)
    unless source_recipe
      return Result.new(recipe: nil, source_recipe: nil, status: :not_found,
                        error: 'Shared recipe not found', domain: nil)
    end

    copied = source_recipe.dup
    copied.user = current_user
    copied.source = source_recipe.public_url
    copied.favorite = false
    copied.shared_id = nil
    copied.collections = []
    copied.cooks_count = 0
    copied.last_cooked_at = nil
    if copied.save
      Result.new(recipe: copied, source_recipe: source_recipe, status: :duplicated, error: nil, domain: nil)
    else
      Result.new(recipe: nil, source_recipe: source_recipe, status: :invalid,
                 error: copied.errors.full_messages.to_sentence, domain: nil)
    end
  end

  def import_web_recipe
    recipe_data = master_scrape(@url)
    if recipe_data.blank? || recipe_data[:title].blank?
      return Result.new(recipe: nil, source_recipe: nil, status: :unsupported,
                        error: 'Could not import recipe from URL', domain: nil)
    end

    recipe = create_recipe(recipe_data, @url)
    if recipe.persisted?
      Result.new(recipe: recipe, source_recipe: nil, status: :imported,
                 error: nil, domain: find_domain_name(@url).humanize)
    else
      Result.new(recipe: nil, source_recipe: nil, status: :invalid,
                 error: recipe.errors.full_messages.to_sentence, domain: nil)
    end
  end
end
