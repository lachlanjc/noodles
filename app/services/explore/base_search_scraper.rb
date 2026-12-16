require 'cgi'
require 'json'
require 'uri'

module Explore
  class BaseSearchScraper
    def initialize(http_client: HttpClient.new)
      @http_client = http_client
    end

    def scrape(query)
      normalized = query.to_s.squish
      return [] if normalized.blank?

      html = @http_client.get(search_url(normalized))
      doc = Nokogiri::HTML(html)
      results = Array(parse_results(doc)).compact
      results
        .reject { |item| item['url'].blank? || item['title'].blank? }
        .uniq { |item| item['url'] }
    rescue Explore::HttpClient::Error, JSON::ParserError, URI::InvalidURIError => e
      if defined?(Rails) && Rails.logger
        Rails.logger.warn("[#{self.class.name}] #{e.class}: #{e.message}")
      end
      []
    end

    protected

    def search_url(_query)
      raise NotImplementedError
    end

    def parse_results(_doc)
      raise NotImplementedError
    end

    def clean_text(str)
      return '' if str.blank?

      Nokogiri::HTML::DocumentFragment.parse(str.to_s).text.gsub("\u00A0", ' ').squish
    end

    def absolute_url(base, href)
      return nil if href.blank?

      resolved = URI.join(base, href.to_s.strip)
      return nil unless resolved.is_a?(URI::HTTP) || resolved.is_a?(URI::HTTPS)

      resolved.to_s
    rescue URI::InvalidURIError
      nil
    end

    def sanitize_image_url(url, placeholder_pattern: nil)
      candidate = url.to_s.strip
      return nil if candidate.blank?
      return nil if placeholder_pattern && candidate.match?(placeholder_pattern)
      return nil unless candidate.start_with?('https://', 'http://', 'data:image/')

      candidate
    end

    def build_result(url:, title:, description: nil, image: nil)
      {
        'url' => url,
        'title' => title,
        'description' => description.to_s,
        'image' => image
      }
    end
  end
end
