# pverify-rb

A small, dependency-light Ruby client for the [pVerify](https://www.pverify.com/) insurance
eligibility and discovery API. It handles OAuth2 token authentication (with caching and transparent
refresh) and exposes pVerify operations behind an idiomatic Ruby interface.

Built entirely on the Ruby standard library — **no runtime dependencies**.

## Contents

- [Features](#features)
- [Installation](#installation)
- [Quick start](#quick-start)
- [Configuration](#configuration)
- [Authentication](#authentication)
- [API reference](#api-reference)
  - [`eligibility_summary`](#eligibility_summarypayload)
  - [`insurance_discovery`](#insurance_discoverypayload)
  - [`insurance_discovery_result`](#insurance_discovery_resultrequest_id)
- [Responses](#responses)
- [Error handling](#error-handling)
- [Verifying authentication](#verifying-authentication)
- [Thread safety](#thread-safety)
- [Development](#development)
- [License](#license)

## Features

- OAuth2 client-credentials authentication, fully managed for you.
- Token caching with automatic refresh shortly before expiry.
- Eligibility Summary and Insurance Discovery operations.
- A small, predictable error hierarchy — transport and API failures never leak the underlying
  `Net::HTTP` exceptions.
- Zero runtime dependencies; safe to embed in any Ruby or Rails application.

## Installation

The gem is named `pverify` (the `-rb` in the repository name is not part of the gem name). Add it to
your Gemfile from the git source:

```ruby
# PVerify Integration
gem "pverify", git: "https://github.com/polyglot-solutions/pverify-rb"
```

To pin to a branch or release, add `branch:` or `tag:`:

```ruby
gem "pverify", git: "https://github.com/polyglot-solutions/pverify-rb", branch: "main"
```

Then run `bundle install`. Requires Ruby >= 3.1.

## Quick start

```ruby
require "pverify"

# Reads PVERIFY_CLIENT_API_ID / PVERIFY_CLIENT_API_SECRET / PVERIFY_BASE_URL from the environment.
client = PVerify::Client.new(PVerify::Configuration.from_env)

result = client.eligibility_summary(
  payerCode: "00001"
  # ...remaining inquiry fields per the pVerify API spec
)

result.dig("PlanCoverageSummary", "Status")
```

## Configuration

Credentials and connection settings are held by a `PVerify::Configuration`. There are three ways to
build one.

### From the environment (recommended)

Copy `.env.example` to `.env` and fill in your values (`.env` is gitignored — never commit it):

```
PVERIFY_CLIENT_API_ID=your-client-id
PVERIFY_CLIENT_API_SECRET=your-client-secret
PVERIFY_BASE_URL=https://testapi.pverify.com   # omit for production (https://api.pverify.com)
PVERIFY_TIMEOUT=30                              # optional, seconds
```

```ruby
config = PVerify::Configuration.from_env
client = PVerify::Client.new(config)
```

In a host app that already manages its own environment, just call `from_env` — there is no need for
the `dotenv` gem (it is only a development dependency of this project).

### Explicitly

```ruby
config = PVerify::Configuration.new(
  client_api_id:     "your-client-id",
  client_api_secret: "your-client-secret",
  base_url:          "https://testapi.pverify.com", # defaults to https://api.pverify.com
  timeout:           30                             # seconds, defaults to 30
)
client = PVerify::Client.new(config)
```

### A shared default

For simple apps you can configure a process-wide default and construct clients with no arguments:

```ruby
PVerify.configure do |c|
  c.client_api_id     = ENV.fetch("PVERIFY_CLIENT_API_ID")
  c.client_api_secret = ENV.fetch("PVERIFY_CLIENT_API_SECRET")
  c.base_url          = "https://testapi.pverify.com" # omit for production
end

client = PVerify::Client.new # uses PVerify.configuration
```

### Configuration options

| Option              | ENV var                     | Default                     | Description                          |
| ------------------- | --------------------------- | --------------------------- | ------------------------------------ |
| `client_api_id`     | `PVERIFY_CLIENT_API_ID`     | —                           | Your pVerify Client API Id (required) |
| `client_api_secret` | `PVERIFY_CLIENT_API_SECRET` | —                           | Your pVerify Client API Secret (required) |
| `base_url`          | `PVERIFY_BASE_URL`          | `https://api.pverify.com`   | API base URL; use `https://testapi.pverify.com` for the test environment |
| `timeout`           | `PVERIFY_TIMEOUT`           | `30`                        | Open/read timeout in seconds         |

Configuration is validated when a `Client` is created. Missing credentials raise
`PVerify::ConfigurationError`. You can also validate eagerly with `config.validate!`.

## Authentication

You generally don't call this directly — every operation acquires a token automatically. But it is
available:

```ruby
client.access_token # => "eyJ0eXAiOi..."
```

The client exchanges your credentials at `POST /Token` (`grant_type=client_credentials`), caches the
returned bearer token, and reuses it until shortly before it expires (a 60-second safety skew), at
which point the next call transparently fetches a fresh one. Every API request is sent with
`Authorization: Bearer <token>` and the `Client-API-Id` header.

A rejected token exchange raises `PVerify::AuthenticationError`.

## API reference

All operations are instance methods on `PVerify::Client`. Request payloads are passed as Ruby hashes
(symbol or string keys) and serialized to JSON. Responses are returned as parsed Ruby hashes — see
[Responses](#responses).

### `eligibility_summary(payload)`

Runs an eligibility summary inquiry (`POST /API/EligibilitySummary`).

```ruby
result = client.eligibility_summary(
  payerCode:        "00001",
  provider:         { lastName: "Smith", npi: "1234567890" },
  subscriber:       { firstName: "Jane", lastName: "Doe", dob: "01/01/1980", memberID: "W123456789" },
  isSubscriberPatient: "True",
  doS_StartDate:    "01/01/2026",
  doS_EndDate:      "01/01/2026",
  serviceCodes:     ["30"]
  # ...see the pVerify API documentation for the full field list
)

result.dig("PlanCoverageSummary", "Status") # => "Active"
```

Returns the parsed response hash. Raises `PVerify::ResponseError` on a non-2xx response.

### `insurance_discovery(payload)`

Submits an Insurance Discovery inquiry (`POST /api/InsuranceDiscovery`). Discovery finds active
coverage for a patient when the payer/member is unknown.

```ruby
submission = client.insurance_discovery(
  patientFirstName: "Jane",
  patientLastName:  "Doe",
  patientDOB:       "01/01/1980",
  patientGender:    "Female",
  patientStateId:   "AL",
  patientSSN:       "...",        # optional, improves matching
  doS_StartDate:    "01/01/2026",
  doS_EndDate:      "01/01/2026",
  location:         "...",        # optional
  notes:            "..."         # optional
)

submission["requestID"]         # => 467
submission["apiResponseCode"]   # => "0" on success
```

Accepted request fields: `patientFirstName`, `patientLastName`, `patientDOB`, `patientGender`,
`patientSSN`, `patientStateId`, `doS_StartDate`, `doS_EndDate`, `location`, `notes`.

Returns the parsed response hash, including a `requestID` used to retrieve the full summary. Raises
`PVerify::ResponseError` on a non-2xx response.

### `insurance_discovery_result(request_id)`

Fetches a previously submitted Insurance Discovery summary by its request id
(`GET /api/GetInusuranceDiscoverySummaryResponse/{requestId}`).

```ruby
result = client.insurance_discovery_result(submission["requestID"])

result["payerName"]       # => "Aetna"
result["payerFound"]      # => true
result.dig("planCoverageSummary", "status")
```

The `request_id` is URL-encoded before being placed in the path. Returns the parsed response hash.
Raises `PVerify::ResponseError` on a non-2xx response (e.g. an unknown id returns HTTP 400/404).

> Discovery is asynchronous on pVerify's side. After submitting, allow a short delay before calling
> `insurance_discovery_result`, and poll if the summary is not yet ready.

## Responses

Successful responses are returned as parsed Ruby hashes with **camelCase string keys**.

pVerify itself is inconsistent — successful responses come back in PascalCase (`RequestID`,
`APIResponseCode`) while error responses use camelCase (`requestID`, `apiResponseCode`). The client
normalizes every response (recursively, including nested hashes and arrays) so you always read the
same casing:

```ruby
result["requestID"]
result["payerName"]
result.dig("planCoverageSummary", "status")
```

The same normalization is applied to the `body` of a `PVerify::ResponseError`. A non-JSON or empty
body is returned as a raw string, untouched.

## Error handling

Every error raised by this gem inherits from `PVerify::Error`, so you can rescue broadly or
specifically:

| Error                          | Raised when                                                        |
| ------------------------------ | ------------------------------------------------------------------ |
| `PVerify::ConfigurationError`  | Required configuration (credentials) is missing or blank.          |
| `PVerify::AuthenticationError` | The token exchange was rejected (bad credentials).                 |
| `PVerify::RequestError`        | A transport-level failure (timeout, connection refused, DNS, ...). |
| `PVerify::ResponseError`       | pVerify returned a non-2xx response. Exposes `#status` and `#body`. |

```ruby
begin
  result = client.insurance_discovery(patientFirstName: "Jane", patientLastName: "Doe")
rescue PVerify::AuthenticationError => e
  # credentials problem
rescue PVerify::ResponseError => e
  e.status # => 400
  e.body   # => parsed error payload
rescue PVerify::RequestError => e
  # network/timeout problem — safe to retry
rescue PVerify::Error => e
  # anything else from the gem
end
```

Note that a business-level rejection from pVerify (e.g. invalid patient data) is typically returned
as an HTTP 200 with an `apiResponseCode` such as `"InvalidRequest"` in the body — inspect the
response rather than relying solely on exceptions.

## Verifying authentication

A rake task performs a live token exchange against the configured environment (reads `.env`):

```bash
bundle exec rake auth_check
# => OK: obtained token from https://testapi.pverify.com (length=256)
```

## Thread safety

A `PVerify::Client` caches a single token and is **not** safe to share across threads without
external synchronization. Use one client per thread (or guard it with a mutex) in multi-threaded
environments such as Sidekiq or Puma.

## Development

```bash
bin/setup            # or: bundle install
bundle exec rake test # run the Minitest suite (fully offline; HTTP stubbed with WebMock)
```

This project is developed test-first with Minitest.

## License

Released under the MIT License. See [LICENSE.txt](LICENSE.txt).
