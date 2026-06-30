# frozen_string_literal: true

require "test_helper"

module PVerify
  class ResponseNormalizerTest < Minitest::Test
    def normalize(obj)
      ResponseNormalizer.call(obj)
    end

    def test_lowercases_a_single_leading_capital
      assert_equal({ "requestID" => 1 }, normalize("RequestID" => 1))
      assert_equal({ "payerName" => "x" }, normalize("PayerName" => "x"))
    end

    def test_collapses_leading_acronym_followed_by_a_word
      assert_equal({ "apiResponseCode" => "0" }, normalize("APIResponseCode" => "0"))
      assert_equal({ "ediErrorMessage" => nil }, normalize("EDIErrorMessage" => nil))
      assert_equal({ "pcpAuthInfoSummary" => {} }, normalize("PCPAuthInfoSummary" => {}))
      assert_equal({ "isHMOPlan" => false }, normalize("IsHMOPlan" => false))
    end

    def test_lowercases_an_all_caps_key
      assert_equal({ "dos" => "x" }, normalize("DOS" => "x"))
      assert_equal({ "mbi" => "x" }, normalize("MBI" => "x"))
    end

    def test_is_idempotent_for_already_camel_case_keys
      assert_equal({ "requestID" => 1 }, normalize("requestID" => 1))
      assert_equal({ "payerFound" => true }, normalize("payerFound" => true))
    end

    def test_recurses_into_nested_hashes
      input = { "DemographicInfo" => { "Subscriber" => { "FirstName" => "Jane" } } }
      expected = { "demographicInfo" => { "subscriber" => { "firstName" => "Jane" } } }

      assert_equal expected, normalize(input)
    end

    def test_recurses_into_arrays_of_hashes
      input = { "ServiceDetails" => [{ "ServiceName" => "A" }, { "ServiceName" => "B" }] }
      expected = { "serviceDetails" => [{ "serviceName" => "A" }, { "serviceName" => "B" }] }

      assert_equal expected, normalize(input)
    end

    def test_leaves_scalars_untouched
      assert_nil normalize(nil)
      assert_equal "raw string body", normalize("raw string body")
      assert_equal 42, normalize(42)
    end

    def test_preserves_underscored_acronym_keys_deterministically
      assert_equal(
        { "hbpc_Deductible_OOP_Summary" => 1 },
        normalize("HBPC_Deductible_OOP_Summary" => 1)
      )
    end
  end
end
