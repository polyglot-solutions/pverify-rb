# frozen_string_literal: true

require "net/http"
require "uri"
require "json"

module PVerify
  # Thin wrapper over Net::HTTP. Knows how to send form-encoded and JSON
  # requests, parse JSON responses, and translate transport-level failures
  # into {RequestError}. This is the single seam where the gem touches the
  # network, which keeps the rest of the client easy to test.
  class Connection
    # A parsed HTTP response. +body+ is the decoded JSON (Hash/Array) when the
    # response is JSON, otherwise the raw String.
    Response = Struct.new(:status, :body, :raw_body, keyword_init: true) do
      def success?
        status.between?(200, 299)
      end
    end

    def initialize(base_url:, timeout: Configuration::DEFAULT_TIMEOUT)
      @base_url = base_url
      @timeout = timeout
    end

    # @return [Response]
    def get(path, headers = {})
      perform(Net::HTTP::Get.new(uri_for(path)), headers)
    end

    # @return [Response]
    def post_form(path, params, headers = {})
      request = Net::HTTP::Post.new(uri_for(path))
      request.set_form_data(params)
      perform(request, headers)
    end

    # @return [Response]
    def post_json(path, payload, headers = {})
      request = Net::HTTP::Post.new(uri_for(path))
      request["Content-Type"] = "application/json"
      request.body = JSON.generate(payload)
      perform(request, headers)
    end

    private

    def uri_for(path)
      URI.join(@base_url, path)
    end

    def perform(request, headers)
      request["Accept"] = "application/json"
      headers.each { |key, value| request[key] = value }

      uri = request.uri
      http = Net::HTTP.new(uri.host, uri.port)
      http.use_ssl = uri.scheme == "https"
      http.open_timeout = @timeout
      http.read_timeout = @timeout

      response = http.request(request)
      build_response(response)
    rescue Timeout::Error, IOError, SocketError, SystemCallError => e
      raise RequestError, "request to #{request.uri} failed: #{e.message}"
    end

    def build_response(response)
      raw = response.body.to_s
      Response.new(status: response.code.to_i, body: parse_body(response, raw), raw_body: raw)
    end

    def parse_body(response, raw)
      return raw if raw.empty?
      return raw unless response["Content-Type"].to_s.include?("json")

      JSON.parse(raw)
    rescue JSON::ParserError
      raw
    end
  end
end
