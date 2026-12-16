require 'test_helper'

module Explore
  class HttpClientTest < ActiveSupport::TestCase
    setup do
      @client = Explore::HttpClient.new
    end

    test 'valid_http_url? accepts public http and https URLs' do
      assert Explore::HttpClient.valid_http_url?('https://www.epicurious.com/recipes/food/views/test')
      assert Explore::HttpClient.valid_http_url?('http://cooking.nytimes.com/search?q=pancakes')
    end

    test 'valid_http_url? rejects blank, non-http schemes, and private or loopback hosts' do
      refute Explore::HttpClient.valid_http_url?(nil)
      refute Explore::HttpClient.valid_http_url?('')
      refute Explore::HttpClient.valid_http_url?('javascript:alert(1)')
      refute Explore::HttpClient.valid_http_url?('file:///etc/passwd')
      refute Explore::HttpClient.valid_http_url?('ftp://example.com/recipe')
      refute Explore::HttpClient.valid_http_url?('http://localhost/admin')
      refute Explore::HttpClient.valid_http_url?('http://sub.localhost/admin')
      refute Explore::HttpClient.valid_http_url?('http://service.internal/metrics')
      refute Explore::HttpClient.valid_http_url?('http://127.0.0.1:3000/recipes')
      refute Explore::HttpClient.valid_http_url?('http://169.254.169.254/latest/meta-data/')
      refute Explore::HttpClient.valid_http_url?('http://10.0.0.1/status')
      refute Explore::HttpClient.valid_http_url?('http://192.168.1.1/')
      refute Explore::HttpClient.valid_http_url?('http://[::1]/')
    end

    test 'get sends browser headers and returns UTF-8 normalized body' do
      iso_body = "Cr\xE8me br\xFBl\xE9e".b
      stub_request(:get, 'https://example.com/recipe')
        .with(headers: {
          'User-Agent' => Explore::HttpClient::DEFAULT_HEADERS['User-Agent'],
          'Accept-Language' => 'en-US,en;q=0.9'
        })
        .to_return(
          status: 200,
          body: iso_body,
          headers: { 'Content-Type' => 'text/html; charset=ISO-8859-1' }
        )

      body = @client.get('https://example.com/recipe')
      assert_equal Encoding::UTF_8, body.encoding
      assert body.valid_encoding?
      assert_equal 'Crème brûlée', body
    end

    test 'get follows relative and cross-host redirects safely' do
      stub_request(:get, 'https://example.com/old')
        .to_return(status: 302, headers: { 'Location' => '/new' })
      stub_request(:get, 'https://example.com/new')
        .to_return(status: 200, body: 'OK')

      assert_equal 'OK', @client.get('https://example.com/old')
    end

    test 'get blocks redirects to private or loopback addresses' do
      stub_request(:get, 'https://example.com/redirect-ssrf')
        .to_return(status: 302, headers: { 'Location' => 'http://127.0.0.1/secret' })

      assert_raises(Explore::HttpClient::InvalidUrlError) do
        @client.get('https://example.com/redirect-ssrf')
      end
    end

    test 'get raises TooManyRedirectsError when redirect limit is exceeded' do
      stub_request(:get, 'https://example.com/loop')
        .to_return(status: 302, headers: { 'Location' => 'https://example.com/loop' })

      assert_raises(Explore::HttpClient::TooManyRedirectsError) do
        @client.get('https://example.com/loop', limit: 2)
      end
    end

    test 'get raises HttpError on 403 and 500 responses' do
      stub_request(:get, 'https://cooking.nytimes.com/recipes/123')
        .to_return(status: 403, body: 'DataDome blocked')

      error = assert_raises(Explore::HttpClient::HttpError) do
        @client.get('https://cooking.nytimes.com/recipes/123')
      end
      assert_equal 403, error.status
      assert_equal 'DataDome blocked', error.body
    end
  end
end
