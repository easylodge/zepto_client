require "json"

module ZeptoHelpers
  SANDBOX_URL = "https://api.sandbox.zeptopayments.com/".freeze
  LIVE_URL = "https://api.zeptopayments.com/".freeze

  # Not a real token: every request is answered by a cassette or a stub.
  TEST_TOKEN = "test-token".freeze

  def zepto_api(token: TEST_TOKEN)
    ZeptoClient::Api.new(token: token, live: false)
  end

  # The one request the example sent, as WebMock saw it. The registry keys are
  # distinct requests and the values are how often each was made, so a request sent
  # twice is one key with a count of 2: count the values, or a double send passes.
  def sent_request
    counts = WebMock::RequestRegistry.instance.requested_signatures.hash
    total = counts.values.sum
    raise "expected exactly one request, got #{total}" unless total == 1

    counts.keys.first
  end

  # The request body as a hash, whether it went as JSON or as a form.
  def sent_params(request = sent_request)
    return {} if request.body.to_s.empty?
    return JSON.parse(request.body) if json?(request)

    WebMock::Util::QueryMapper.query_to_values(request.body, notation: :subscript)
  end

  # `expected` as Zepto receives it. A form turns every value into a string and nil
  # into ""; JSON keeps the types. The gem sends a form today; Zepto's docs say JSON
  # (see the pending "sends JSON" examples).
  def as_sent(expected, request = sent_request)
    json?(request) ? JSON.parse(JSON.generate(expected)) : formify(expected)
  end

  private

  def json?(request)
    request.headers.to_h.any? { |name, value| name.casecmp?("Content-Type") && value.to_s.include?("json") }
  end

  def formify(value)
    case value
    when Hash then value.to_h { |key, v| [key.to_s, formify(v)] }
    when nil then ""
    else value.to_s
    end
  end
end

RSpec.configure do |config|
  config.include ZeptoHelpers
end
