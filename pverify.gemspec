# frozen_string_literal: true

require_relative "lib/pverify/version"

Gem::Specification.new do |spec|
  spec.name = "pverify"
  spec.version = PVerify::VERSION
  spec.authors = ["saulm"]
  spec.email = ["saul@wovenxhealth.com"]

  spec.summary = "Ruby client for pVerify insurance eligibility verification services."
  spec.description = "A small, dependency-light Ruby client for the pVerify REST API: " \
                     "token authentication, eligibility inquiries, and typed responses."
  spec.homepage = "https://github.com/wovenx/pverify-rb"
  spec.license = "MIT"
  spec.required_ruby_version = ">= 3.1"

  spec.metadata["homepage_uri"] = spec.homepage
  spec.metadata["source_code_uri"] = spec.homepage
  spec.metadata["rubygems_mfa_required"] = "true"

  spec.files = Dir.glob("lib/**/*.rb") + ["README.md", "LICENSE.txt"]
  spec.require_paths = ["lib"]

  # Runtime dependencies: none. The client is built on the standard library
  # (net/http, json, uri) to keep the gem embeddable in any host application.

  spec.add_development_dependency "dotenv", "~> 3.1"
  spec.add_development_dependency "minitest", "~> 5.20"
  spec.add_development_dependency "rake", "~> 13.0"
  spec.add_development_dependency "webmock", "~> 3.19"
end
