require 'ipaddr'
require 'net/http'
require 'openssl'
require 'uri'

module Explore
  class HttpClient
    OPEN_TIMEOUT = 5
    READ_TIMEOUT = 10
    MAX_REDIRECTS = 5

    DEFAULT_HEADERS = {
      'User-Agent' => 'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36',
      'Accept' => 'text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8',
      'Accept-Language' => 'en-US,en;q=0.9'
    }.freeze

    PRIVATE_IP_RANGES = [
      IPAddr.new('0.0.0.0/8'),
      IPAddr.new('10.0.0.0/8'),
      IPAddr.new('100.64.0.0/10'),
      IPAddr.new('127.0.0.0/8'),
      IPAddr.new('169.254.0.0/16'),
      IPAddr.new('172.16.0.0/12'),
      IPAddr.new('192.0.0.0/24'),
      IPAddr.new('192.168.0.0/16'),
      IPAddr.new('198.18.0.0/15'),
      IPAddr.new('224.0.0.0/4'),
      IPAddr.new('240.0.0.0/4'),
      IPAddr.new('::/128'),
      IPAddr.new('::1/128'),
      IPAddr.new('fc00::/7'),
      IPAddr.new('fe80::/10'),
      IPAddr.new('ff00::/8')
    ].freeze

    class Error < StandardError; end
    class InvalidUrlError < Error; end
    class TooManyRedirectsError < Error; end

    class HttpError < Error
      attr_reader :status, :url, :body

      def initialize(status, url, body = nil)
        @status = status.to_i
        @url = url
        @body = body
        super("HTTP #{@status} fetching #{url}")
      end
    end

    def self.valid_http_url?(url)
      raw = url.to_s.strip
      return false if raw.blank?

      uri = URI.parse(raw)
      return false unless uri.is_a?(URI::HTTP) || uri.is_a?(URI::HTTPS)

      host = uri.host.to_s.downcase
      return false if host.blank?
      return false if host == 'localhost' || host.end_with?('.localhost', '.local', '.internal')

      normalized_host = host.delete_prefix('[').delete_suffix(']')
      begin
        ip = IPAddr.new(normalized_host)
        return false if private_or_reserved_ip?(ip)
      rescue IPAddr::InvalidAddressError
        # Standard domain hostname
      end

      true
    rescue URI::InvalidURIError
      false
    end

    def self.private_or_reserved_ip?(ip)
      target = ip.ipv4_mapped? ? ip.native : ip
      PRIVATE_IP_RANGES.any? { |range| range.include?(target) }
    end
    private_class_method :private_or_reserved_ip?

    def get(url, headers: {}, limit: MAX_REDIRECTS)
      raise InvalidUrlError, "Invalid URL: #{url}" unless self.class.valid_http_url?(url)

      uri = URI.parse(url.to_s.strip)
      request = Net::HTTP::Get.new(uri)
      DEFAULT_HEADERS.merge(headers).each do |key, value|
        request[key] = value
      end

      response = Net::HTTP.start(
        uri.hostname,
        uri.port,
        use_ssl: uri.scheme == 'https',
        open_timeout: OPEN_TIMEOUT,
        read_timeout: READ_TIMEOUT
      ) do |http|
        http.request(request)
      end

      case response
      when Net::HTTPSuccess
        normalize_encoding(response)
      when Net::HTTPRedirection
        raise TooManyRedirectsError, "Too many redirects fetching #{url}" if limit <= 0

        location = response['location']
        raise HttpError.new(response.code, url, response.body) if location.blank?

        next_url = URI.join(uri, location).to_s
        get(next_url, headers: headers, limit: limit - 1)
      else
        raise HttpError.new(response.code, url, response.body)
      end
    rescue Error
      raise
    rescue URI::InvalidURIError => e
      raise InvalidUrlError, e.message
    rescue Timeout::Error, SocketError, SystemCallError, IOError, OpenSSL::SSL::SSLError, Net::HTTPExceptions => e
      raise Error, "Failed fetching #{url}: #{e.class} #{e.message}"
    end

    private

    def normalize_encoding(response)
      body = response.body.to_s.dup
      charset = response.type_params['charset'] if response.respond_to?(:type_params)
      if charset.present?
        begin
          encoding = Encoding.find(charset)
          body.force_encoding(encoding)
          return body.scrub('') if encoding == Encoding::UTF_8

          return body.encode(Encoding::UTF_8, invalid: :replace, undef: :replace, replace: '').scrub('')
        rescue ArgumentError, EncodingError
        end
      end

      body.force_encoding(Encoding::UTF_8).scrub('')
    end
  end
end
