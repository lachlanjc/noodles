require 'httpx'
require 'openssl'
require 'timeout'
require 'uri'

module Explore
  class HttpClient
    MAX_REDIRECTS = 5
    TIMEOUTS = {
      connect_timeout: 5,
      read_timeout: 10,
      total_request_timeout: 15
    }.freeze

    DEFAULT_HEADERS = {
      'User-Agent' => 'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36',
      'Accept' => 'text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8',
      'Accept-Language' => 'en-US,en;q=0.9'
    }.freeze

    class Error < StandardError; end

    def self.valid_http_url?(url)
      uri = URI.parse(url.to_s.strip)
      (uri.is_a?(URI::HTTP) || uri.is_a?(URI::HTTPS)) && uri.host.present?
    rescue URI::InvalidURIError
      false
    end

    def get(url, headers: {}, max_redirects: MAX_REDIRECTS)
      target = url.to_s.strip
      raise Error, "Invalid URL: #{url}" unless self.class.valid_http_url?(target)

      response = build_client(headers: headers, max_redirects: max_redirects).get(target)
      response.raise_for_status
      raise Error, "Unexpected HTTP #{response.status} fetching #{target}" unless response.status.between?(200, 299)

      normalize_utf8(response.body.to_s)
    rescue Error
      raise
    rescue HTTPX::Error, SystemCallError, IOError, OpenSSL::SSL::SSLError, Timeout::Error, URI::InvalidURIError => e
      raise Error, "Failed fetching #{url}: #{e.class} #{e.message}"
    end

    private

    def build_client(headers:, max_redirects:)
      HTTPX
        .plugin(:follow_redirects, max_redirects: max_redirects)
        .plugin(:ssrf_filter)
        .with(
          headers: DEFAULT_HEADERS.merge(headers),
          timeout: TIMEOUTS
        )
    end

    def normalize_utf8(body)
      return body.scrub('') if body.encoding == Encoding::UTF_8

      body.encode(Encoding::UTF_8, invalid: :replace, undef: :replace, replace: '').scrub('')
    end
  end
end
