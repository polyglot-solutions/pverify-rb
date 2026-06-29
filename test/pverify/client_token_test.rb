# frozen_string_literal: true

require "test_helper"

module PVerify
  # Behavior of the client's token acquisition, caching, and refresh.
  class ClientTokenTest < Minitest::Test
    BASE_URL = "https://apitest.pverify.com"

    def setup
      @now = Time.utc(2026, 1, 1, 12, 0, 0)
      @config = Configuration.new(
        client_api_id: "test-id",
        client_api_secret: "test-secret",
        base_url: BASE_URL
      )
    end

    def test_fetches_a_bearer_token_using_client_credentials
      stub = stub_token_request(access_token: "abc123", expires_in: 3600)

      client = build_client
      assert_equal "abc123", client.access_token

      assert_requested(stub)
    end

    def test_sends_client_credentials_in_the_token_request_body
      stub_request(:post, "#{BASE_URL}/Token")
        .with(body: hash_including(
          "grant_type" => "client_credentials",
          "Client_Id" => "test-id",
          "Client_Secret" => "test-secret"
        ))
        .to_return(status: 200, body: token_body("abc123", 3600),
                   headers: { "Content-Type" => "application/json" })

      assert_equal "abc123", build_client.access_token
    end

    def test_caches_the_token_across_calls_until_it_expires
      stub = stub_token_request(access_token: "abc123", expires_in: 3600)

      client = build_client
      3.times { client.access_token }

      assert_requested(stub, times: 1)
    end

    def test_refreshes_the_token_after_it_expires
      stub_request(:post, "#{BASE_URL}/Token")
        .to_return(
          { status: 200, body: token_body("first", 60), headers: json_headers },
          { status: 200, body: token_body("second", 60), headers: json_headers }
        )

      client = build_client
      assert_equal "first", client.access_token

      @now += 120 # advance past the first token's expiry
      assert_equal "second", client.access_token
    end

    def test_raises_authentication_error_on_rejected_credentials
      stub_request(:post, "#{BASE_URL}/Token")
        .to_return(status: 400, body: '{"error":"invalid_client"}', headers: json_headers)

      error = assert_raises(AuthenticationError) { build_client.access_token }
      assert_match(/invalid_client|authenticat/i, error.message)
    end

    def test_wraps_transport_failures_in_request_error
      stub_request(:post, "#{BASE_URL}/Token").to_timeout

      assert_raises(RequestError) { build_client.access_token }
    end

    private

    def build_client
      Client.new(@config, clock: -> { @now })
    end

    def json_headers
      { "Content-Type" => "application/json" }
    end

    def token_body(access_token, expires_in)
      JSON.generate(access_token: access_token, expires_in: expires_in, token_type: "bearer")
    end

    def stub_token_request(access_token:, expires_in:)
      stub_request(:post, "#{BASE_URL}/Token")
        .to_return(status: 200, body: token_body(access_token, expires_in), headers: json_headers)
    end
  end
end
