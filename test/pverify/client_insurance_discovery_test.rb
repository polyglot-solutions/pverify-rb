# frozen_string_literal: true

require "test_helper"

module PVerify
  class ClientInsuranceDiscoveryTest < Minitest::Test
    BASE_URL = "https://testapi.pverify.com"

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

    # --- POST /api/InsuranceDiscovery -------------------------------------

    def test_insurance_discovery_posts_the_inquiry_with_auth_headers
      stub = stub_request(:post, "#{BASE_URL}/api/InsuranceDiscovery")
        .with(
          headers: {
            "Authorization" => "Bearer tok-xyz",
            "Client-API-Id" => "test-id",
            "Content-Type" => "application/json"
          },
          body: hash_including(
            "patientFirstName" => "Jane",
            "patientLastName" => "Doe",
            "patientDOB" => "01/01/1980"
          )
        )
        # Real success responses are PascalCase; the client normalizes them.
        .to_return(
          status: 200,
          body: JSON.generate(RequestID: 467, APIResponseCode: "0", PayerName: "Aetna"),
          headers: { "Content-Type" => "application/json" }
        )

      result = build_client.insurance_discovery(
        patientFirstName: "Jane",
        patientLastName: "Doe",
        patientDOB: "01/01/1980",
        doS_StartDate: "01/01/2026",
        doS_EndDate: "01/01/2026"
      )

      assert_requested(stub)
      assert_equal 467, result["requestID"]
      assert_equal "0", result["apiResponseCode"]
      assert_equal "Aetna", result["payerName"]
    end

    def test_insurance_discovery_raises_response_error_on_failure
      stub_request(:post, "#{BASE_URL}/api/InsuranceDiscovery")
        .to_return(status: 500, body: '{"APIResponseMessage":"boom"}',
                   headers: { "Content-Type" => "application/json" })

      error = assert_raises(ResponseError) { build_client.insurance_discovery(patientLastName: "Doe") }
      assert_equal 500, error.status
    end

    # --- GET /api/GetInusuranceDiscoverySummaryResponse/{requestId} -------

    def test_insurance_discovery_result_gets_the_summary_by_request_id
      stub = stub_request(:get, "#{BASE_URL}/api/GetInusuranceDiscoverySummaryResponse/467")
        .with(headers: { "Authorization" => "Bearer tok-xyz", "Client-API-Id" => "test-id" })
        .to_return(status: 200, body: JSON.generate(RequestID: 467, PayerName: "Aetna"),
                   headers: { "Content-Type" => "application/json" })

      result = build_client.insurance_discovery_result(467)

      assert_requested(stub)
      assert_equal "Aetna", result["payerName"]
    end

    def test_insurance_discovery_result_url_encodes_the_request_id
      stub = stub_request(:get, "#{BASE_URL}/api/GetInusuranceDiscoverySummaryResponse/a%2Fb")
        .to_return(status: 200, body: JSON.generate(RequestID: "a/b"),
                   headers: { "Content-Type" => "application/json" })

      build_client.insurance_discovery_result("a/b")

      assert_requested(stub)
    end

    def test_insurance_discovery_result_raises_response_error_when_not_found
      stub_request(:get, "#{BASE_URL}/api/GetInusuranceDiscoverySummaryResponse/999")
        .to_return(status: 404, body: "", headers: {})

      error = assert_raises(ResponseError) { build_client.insurance_discovery_result(999) }
      assert_equal 404, error.status
    end

    private

    def build_client
      Client.new(@config)
    end
  end
end
