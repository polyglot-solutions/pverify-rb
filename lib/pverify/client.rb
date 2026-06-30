# frozen_string_literal: true

require "erb"

require_relative "connection"

module PVerify
  # The public entry point for talking to pVerify. Handles authentication
  # (token acquisition, caching, and refresh) and exposes eligibility
  # operations.
  #
  #   client = PVerify::Client.new(PVerify.configuration)
  #   client.access_token # => "..."
  class Client
    TOKEN_PATH = "/Token"
    ELIGIBILITY_SUMMARY_PATH = "/API/EligibilitySummary"
    INSURANCE_DISCOVERY_PATH = "/api/InsuranceDiscovery"
    # Note: pVerify's path contains the misspelled "Inusurance" segment.
    INSURANCE_DISCOVERY_RESULT_PATH = "/api/GetInusuranceDiscoverySummaryResponse"
    # Refresh slightly before the real expiry to avoid using a token that
    # expires mid-flight.
    EXPIRY_SKEW_SECONDS = 60

    attr_reader :config

    # @param config [Configuration]
    # @param connection [Connection, nil] injectable transport (mainly for tests)
    # @param clock [#call] returns the current Time; injectable for tests
    def initialize(config = PVerify.configuration, connection: nil, clock: -> { Time.now })
      @config = config.validate!
      @clock = clock
      @connection = connection || Connection.new(base_url: config.base_url, timeout: config.timeout)
      @token = nil
      @token_expires_at = nil
    end

    # A valid bearer token, fetched and cached transparently. Refreshes when
    # the cached token is absent or expired.
    # @return [String]
    def access_token
      return @token if token_valid?

      fetch_token!
      @token
    end

    # Run an eligibility summary inquiry.
    # @param payload [Hash] the inquiry body, sent as JSON
    # @return [Hash] the parsed response body
    # @raise [ResponseError] if pVerify returns an unsuccessful response
    def eligibility_summary(payload)
      post(ELIGIBILITY_SUMMARY_PATH, payload)
    end

    # Submit an Insurance Discovery inquiry. Returns the response containing a
    # +RequestID+ that can later be passed to {#insurance_discovery_result}.
    # @param payload [Hash] the inquiry body, sent as JSON
    # @return [Hash] the parsed response body
    # @raise [ResponseError] if pVerify returns an unsuccessful response
    def insurance_discovery(payload)
      post(INSURANCE_DISCOVERY_PATH, payload)
    end

    # Fetch a previously submitted Insurance Discovery summary by its request id.
    # @param request_id [String, Integer] the +RequestID+ from {#insurance_discovery}
    # @return [Hash] the parsed response body
    # @raise [ResponseError] if pVerify returns an unsuccessful response
    def insurance_discovery_result(request_id)
      get("#{INSURANCE_DISCOVERY_RESULT_PATH}/#{ERB::Util.url_encode(request_id.to_s)}")
    end

    private

    # Authenticated JSON POST against an API endpoint.
    def post(path, payload)
      check(path, @connection.post_json(path, payload, auth_headers))
    end

    # Authenticated GET against an API endpoint.
    def get(path)
      check(path, @connection.get(path, auth_headers))
    end

    def check(path, response)
      unless response.success?
        raise ResponseError.new(
          "pVerify request to #{path} failed (HTTP #{response.status})",
          status: response.status,
          body: ResponseNormalizer.call(response.body)
        )
      end

      ResponseNormalizer.call(response.body)
    end

    def auth_headers
      {
        "Authorization" => "Bearer #{access_token}",
        "Client-API-Id" => config.client_api_id
      }
    end

    def token_valid?
      return false if @token.nil? || @token_expires_at.nil?

      @clock.call < @token_expires_at
    end

    def fetch_token!
      response = @connection.post_form(TOKEN_PATH, {
        "grant_type" => "client_credentials",
        "Client_Id" => config.client_api_id,
        "Client_Secret" => config.client_api_secret
      })

      unless response.success?
        raise AuthenticationError, authentication_error_message(response)
      end

      body = response.body
      unless body.is_a?(Hash) && body["access_token"]
        raise AuthenticationError, "token response did not include an access_token"
      end

      @token = body["access_token"]
      expires_in = (body["expires_in"] || 0).to_i
      @token_expires_at = @clock.call + [expires_in - EXPIRY_SKEW_SECONDS, 0].max
    end

    def authentication_error_message(response)
      detail = response.body.is_a?(Hash) ? response.body["error"] : nil
      "authentication failed (HTTP #{response.status})#{detail ? ": #{detail}" : ""}"
    end
  end
end
