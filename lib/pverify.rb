# frozen_string_literal: true

require_relative "pverify/version"
require_relative "pverify/errors"
require_relative "pverify/configuration"
require_relative "pverify/response_normalizer"
require_relative "pverify/client"

# Top-level namespace for the pVerify eligibility client.
module PVerify
  class << self
    # The shared configuration used by callers that don't pass their own.
    # @return [Configuration]
    def configuration
      @configuration ||= Configuration.new
    end

    # Configure the shared client.
    #
    #   PVerify.configure do |c|
    #     c.client_api_id = ENV.fetch("PVERIFY_CLIENT_API_ID")
    #     c.client_api_secret = ENV.fetch("PVERIFY_CLIENT_API_SECRET")
    #   end
    #
    # @yield [Configuration]
    # @return [Configuration]
    def configure
      yield configuration if block_given?
      configuration
    end

    # Discard the shared configuration. Primarily useful in tests.
    # @return [void]
    def reset_configuration!
      @configuration = nil
    end
  end
end
