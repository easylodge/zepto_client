# Fails if WebMock ever stops blocking real requests.
#
# Nothing here can reach Zepto even if the guard breaks: the Zepto hosts are only
# checked with WebMock.net_connect_allowed?, which sends nothing, and the requests
# that are actually made go to a reserved domain that never resolves.
RSpec.describe "WebMock guard" do
  it "blocks an unstubbed request" do
    expect { HTTParty.get("https://example.invalid/") }.to raise_error(WebMock::NetConnectNotAllowedError)
  end

  it "would block the Zepto sandbox and live hosts" do
    %w[sandbox live].each do |mode|
      url = ZeptoClient::Api.new(token: "test-token", live: mode == "live").base_url

      expect(WebMock.net_connect_allowed?(URI(url))).to be_falsey, "#{mode} host #{url} is not blocked"
    end
  end

  # ZeptoClient::Api wraps every call in a bare `rescue`. WebMock's error inherits
  # from Exception, not StandardError, so it gets through; this pins that down.
  it "is not swallowed by the client's rescue" do
    api = ZeptoClient::Api.new(token: "test-token")
    api.base_url = "https://zepto.invalid/"

    expect { api.list_contacts }.to raise_error(WebMock::NetConnectNotAllowedError)
  end
end
