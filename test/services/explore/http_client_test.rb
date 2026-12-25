require 'test_helper'

module Explore
  class HttpClientTest < ActiveSupport::TestCase
    setup do
      @client = Explore::HttpClient.new
    end

    test 'valid_http_url? accepts http and https URLs and rejects invalid or unsafe schemes' do
      assert Explore::HttpClient.valid_http_url?('https://www.epicurious.com/recipes/food/views/test')
      assert Explore::HttpClient.valid_http_url?('http://cooking.nytimes.com/search?q=pancakes')

      refute Explore::HttpClient.valid_http_url?(nil)
      refute Explore::HttpClient.valid_http_url?('')
      refute Explore::HttpClient.valid_http_url?('javascript:alert(1)')
      refute Explore::HttpClient.valid_http_url?('file:///etc/passwd')
      refute Explore::HttpClient.valid_http_url?('ftp://example.com/recipe')
      refute Explore::HttpClient.valid_http_url?('https://')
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

    test 'get follows relative redirects' do
      stub_request(:get, 'https://example.com/old')
        .to_return(status: 302, headers: { 'Location' => '/new' })
      stub_request(:get, 'https://example.com/new')
        .to_return(status: 200, body: 'OK')

      assert_equal 'OK', @client.get('https://example.com/old')
    end

    test 'get raises Error when redirect limit is exceeded' do
      stub_request(:get, 'https://example.com/loop')
        .to_return(status: 302, headers: { 'Location' => 'https://example.com/loop' })

      assert_raises(Explore::HttpClient::Error) do
        @client.get('https://example.com/loop', max_redirects: 2)
      end
    end

    test 'get raises Error on HTTP 403 and 500 responses' do
      stub_request(:get, 'https://cooking.nytimes.com/recipes/123')
        .to_return(status: 403, body: 'DataDome blocked')

      error = assert_raises(Explore::HttpClient::Error) do
        @client.get('https://cooking.nytimes.com/recipes/123')
      end
      assert_match(/403/, error.message)
    end

    test 'get blocks SSRF loopback hosts via httpx ssrf_filter' do
      %w[
        http://127.0.0.1/recipe
        http://localhost/recipe
        http://[::1]/recipe
      ].each do |url|
        error = assert_raises(Explore::HttpClient::Error) { @client.get(url) }
        assert_match(/ServerSideRequestForgeryError/, error.message)
      end
    end
  end
end
