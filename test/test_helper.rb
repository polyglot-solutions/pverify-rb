# frozen_string_literal: true

$LOAD_PATH.unshift File.expand_path("../lib", __dir__)

require "pverify"

require "minitest/autorun"
require "webmock/minitest"

# No real network calls are allowed in the test suite.
WebMock.disable_net_connect!
