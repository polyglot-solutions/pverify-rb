# frozen_string_literal: true

require "rake/testtask"

Rake::TestTask.new(:test) do |t|
  t.libs << "test"
  t.libs << "lib"
  t.test_files = FileList["test/**/*_test.rb"]
  t.warning = true
end

task default: :test

# Live smoke check against the configured pVerify environment. Loads
# credentials from .env and performs a real token exchange. Not part of the
# test suite (which is fully offline).
desc "Verify authentication against the live pVerify token endpoint (uses .env)"
task :auth_check do
  require "dotenv/load"
  require_relative "lib/pverify"

  config = PVerify::Configuration.from_env
  client = PVerify::Client.new(config)
  token = client.access_token

  puts "OK: obtained token from #{config.base_url} (length=#{token.length})"
end
