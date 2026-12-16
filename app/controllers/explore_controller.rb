class ExploreController < ApplicationController
  include ExploreHelper
  include ScrapingHelper

  def index; end

  def results
    @results = find_explore_results(params[:src], params[:q])
    render :results, layout: false
  end

  def preview
    @url = params[:url].to_s
    @safe_url = Explore::HttpClient.valid_http_url?(@url) ? @url : nil
    recipe_data = @safe_url ? master_scrape(@safe_url) : nil
    @recipe = prepare_explore_preview(recipe_data)
    render :preview, layout: false
  end
end
