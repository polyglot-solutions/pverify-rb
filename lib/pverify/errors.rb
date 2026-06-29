# frozen_string_literal: true

module PVerify
  # Base class for every error raised by this gem. Rescue this to catch
  # anything originating from pverify-rb.
  class Error < StandardError; end

  # Raised when the client is misconfigured (e.g. missing credentials).
  class ConfigurationError < Error; end

  # Raised when authentication with pVerify fails (bad credentials, token
  # exchange rejected).
  class AuthenticationError < Error; end

  # Raised when a request cannot be completed at the transport layer
  # (connection refused, timeout, DNS failure, ...).
  class RequestError < Error; end

  # Raised when pVerify returns an unsuccessful or unparseable response.
  class ResponseError < Error
    attr_reader :status, :body

    def initialize(message, status: nil, body: nil)
      super(message)
      @status = status
      @body = body
    end
  end
end
