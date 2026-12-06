require "vcr"

# Specs never talk to Zepto, the sandbox included. Every response comes from a
# hand-written cassette in spec/cassettes (shapes taken from Zepto's API docs,
# https://docs.zeptopayments.com/reference) or from a WebMock stub. There is no way
# to record a cassette: write it by hand.
#
# Raised for any request a cassette or a stub doesn't answer. It inherits from
# Exception, not StandardError, so ZeptoClient::Api's bare `rescue` can't swallow it
# and turn it into { errors: "Failed to connect to Zepto" }.
class RealRequestBlocked < Exception; end # rubocop:disable Lint/InheritException

VCR.configure do |config|
  config.cassette_library_dir = File.expand_path("../cassettes", __dir__)
  config.hook_into :webmock
  config.configure_rspec_metadata!
  config.ignore_localhost = false
  config.allow_http_connections_when_no_cassette = false
  config.default_cassette_options = {
    record: :none,
    match_requests_on: [:method, :uri],
    allow_unused_http_interactions: false
  }

  # Once VCR is loaded it, not WebMock, decides whether a request goes out. This hook
  # runs before that decision, so a cassette with `record: :all`, an `ignore_hosts`
  # entry or a missing cassette still can't send anything.
  config.before_http_request do |request|
    next if request.stubbed_by_vcr? || request.externally_stubbed?

    raise RealRequestBlocked,
      "Blocked a real #{request.method.upcase} #{request.uri} (#{request.type}). " \
      "Add a hand-written cassette or a WebMock stub."
  end
end
