# frozen_string_literal: true

module PVerify
  # Holds the credentials and connection settings the client needs to talk to
  # pVerify. Build one explicitly and pass it to {Client}, or use
  # {PVerify.configure} for a shared default.
  class Configuration
    PRODUCTION_BASE_URL = "https://api.pverify.com"
    DEFAULT_TIMEOUT = 30

    attr_accessor :client_api_id, :client_api_secret, :base_url, :timeout

    # Build a configuration from environment variables. This is the boundary
    # where the gem reads ENV — everything downstream takes an explicit object.
    #
    #   PVERIFY_CLIENT_API_ID, PVERIFY_CLIENT_API_SECRET,
    #   PVERIFY_BASE_URL (optional), PVERIFY_TIMEOUT (optional)
    #
    # @param env [#[], #key?] defaults to ENV; injectable for tests
    # @return [Configuration]
    def self.from_env(env = ENV)
      new(
        client_api_id: env["PVERIFY_CLIENT_API_ID"],
        client_api_secret: env["PVERIFY_CLIENT_API_SECRET"],
        base_url: env["PVERIFY_BASE_URL"] || PRODUCTION_BASE_URL,
        timeout: env.key?("PVERIFY_TIMEOUT") ? Integer(env["PVERIFY_TIMEOUT"]) : DEFAULT_TIMEOUT
      )
    end

    def initialize(client_api_id: nil, client_api_secret: nil, base_url: PRODUCTION_BASE_URL,
                   timeout: DEFAULT_TIMEOUT)
      @client_api_id = client_api_id
      @client_api_secret = client_api_secret
      @base_url = base_url
      @timeout = timeout
    end

    # @raise [ConfigurationError] if any required setting is missing/blank.
    # @return [Configuration] self, so the call can be chained.
    def validate!
      missing = []
      missing << "client_api_id" if blank?(client_api_id)
      missing << "client_api_secret" if blank?(client_api_secret)

      unless missing.empty?
        raise ConfigurationError, "missing required configuration: #{missing.join(", ")}"
      end

      self
    end

    private

    def blank?(value)
      value.nil? || value.to_s.strip.empty?
    end
  end
end
