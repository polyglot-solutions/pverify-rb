# frozen_string_literal: true

require "test_helper"

module PVerify
  class ClientEligibilityTest < Minitest::Test
    BASE_URL = "https://apitest.pverify.com"

    def setup
      @config = Configuration.new(
        client_api_id: "test-id",
        client_api_secret: "test-secret",
        base_url: BASE_URL
      )
      stub_request(:post, "#{BASE_URL}/Token").to_return(
        status: 200,
        body: JSON.generate(access_token: "tok-xyz", expires_in: 3600, token_type: "bearer"),
        headers: { "Content-Type" => "application/json" }
      )
    end

    def test_posts_the_inquiry_with_bearer_token_and_api_id_headers
      stub = stub_request(:post, "#{BASE_URL}/API/EligibilitySummary")
        .with(
          headers: { "Authorization" => "Bearer tok-xyz", "Client-API-Id" => "test-id" },
          body: hash_including("payerCode" => "00001")
        )
        .to_return(status: 200, body: JSON.generate(PlanCoverageSummary: { Status: "Active" }),
                   headers: { "Content-Type" => "application/json" })

      result = build_client.eligibility_summary(payerCode: "00001")

      assert_requested(stub)
      # pVerify returns PascalCase on success; the client normalizes to camelCase.
      assert_equal "Active", result.dig("planCoverageSummary", "status")
    end

    def test_raises_response_error_on_a_failed_inquiry
      stub_request(:post, "#{BASE_URL}/API/EligibilitySummary")
        .to_return(status: 500, body: '{"message":"boom"}',
                   headers: { "Content-Type" => "application/json" })

      error = assert_raises(ResponseError) { build_client.eligibility_summary(payerCode: "x") }
      assert_equal 500, error.status
    end

    private

    def build_client
      Client.new(@config)
    end
  end
end
