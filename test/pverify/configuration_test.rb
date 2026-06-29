# frozen_string_literal: true

require "test_helper"

module PVerify
  class ConfigurationTest < Minitest::Test
    def test_defaults_to_the_production_base_url
      config = Configuration.new(client_api_id: "id", client_api_secret: "secret")

      assert_equal "https://api.pverify.com", config.base_url
    end

    def test_accepts_a_custom_base_url_for_the_test_environment
      config = Configuration.new(
        client_api_id: "id",
        client_api_secret: "secret",
        base_url: "https://apitest.pverify.com"
      )

      assert_equal "https://apitest.pverify.com", config.base_url
    end

    def test_has_a_sane_default_timeout
      config = Configuration.new(client_api_id: "id", client_api_secret: "secret")

      assert_equal 30, config.timeout
    end

    def test_validate_passes_when_credentials_are_present
      config = Configuration.new(client_api_id: "id", client_api_secret: "secret")

      assert_same config, config.validate!
    end

    def test_validate_raises_when_client_api_id_is_missing
      config = Configuration.new(client_api_id: nil, client_api_secret: "secret")

      error = assert_raises(ConfigurationError) { config.validate! }
      assert_match(/client_api_id/, error.message)
    end

    def test_validate_raises_when_client_api_secret_is_blank
      config = Configuration.new(client_api_id: "id", client_api_secret: "  ")

      error = assert_raises(ConfigurationError) { config.validate! }
      assert_match(/client_api_secret/, error.message)
    end

    def test_from_env_reads_credentials_and_base_url
      env = {
        "PVERIFY_CLIENT_API_ID" => "env-id",
        "PVERIFY_CLIENT_API_SECRET" => "env-secret",
        "PVERIFY_BASE_URL" => "https://testapi.pverify.com"
      }

      config = Configuration.from_env(env)

      assert_equal "env-id", config.client_api_id
      assert_equal "env-secret", config.client_api_secret
      assert_equal "https://testapi.pverify.com", config.base_url
    end

    def test_from_env_defaults_base_url_to_production_when_unset
      config = Configuration.from_env(
        "PVERIFY_CLIENT_API_ID" => "env-id",
        "PVERIFY_CLIENT_API_SECRET" => "env-secret"
      )

      assert_equal Configuration::PRODUCTION_BASE_URL, config.base_url
    end

    def test_from_env_reads_optional_timeout
      config = Configuration.from_env(
        "PVERIFY_CLIENT_API_ID" => "env-id",
        "PVERIFY_CLIENT_API_SECRET" => "env-secret",
        "PVERIFY_TIMEOUT" => "45"
      )

      assert_equal 45, config.timeout
    end

    def test_configure_block_yields_a_configuration
      PVerify.configure do |config|
        config.client_api_id = "block-id"
        config.client_api_secret = "block-secret"
      end

      assert_equal "block-id", PVerify.configuration.client_api_id
    ensure
      PVerify.reset_configuration!
    end
  end
end
