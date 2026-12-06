# Fails if a spec could ever send a real request.
#
# Nothing here can reach Zepto even if the guard breaks: the Zepto hosts are only
# checked with lookups that send nothing, and every request actually made goes to a
# reserved domain that never resolves (.invalid).
RSpec.describe "Real request guard" do
  let(:unreachable) { "https://zepto.invalid/" }

  it "blocks a request outside a cassette" do
    expect { HTTParty.get(unreachable) }.to raise_error(RealRequestBlocked)
  end

  it "blocks an unmatched request inside a cassette" do
    VCR.use_cassette("guard/empty") do
      expect { HTTParty.get(unreachable) }.to raise_error(RealRequestBlocked)
    end
  end

  it "blocks a request even if a cassette asks to record" do
    VCR.use_cassette("guard/record_all", record: :all) do
      expect { HTTParty.get(unreachable) }.to raise_error(RealRequestBlocked)
    end
    expect(File).not_to exist(File.join(VCR.configuration.cassette_library_dir, "guard/record_all.yml"))
  end

  it "blocks a request to an ignored host" do
    VCR.configuration.ignore_hosts("zepto.invalid")
    expect { HTTParty.get(unreachable) }.to raise_error(RealRequestBlocked)
  ensure
    VCR.configuration.unignore_hosts("zepto.invalid")
  end

  # Turning VCR off doesn't skip the hook, and WebMock's own block sits behind it
  # (checked in the next example).
  it "blocks a request with VCR turned off" do
    VCR.turned_off do
      expect { HTTParty.get(unreachable) }.to raise_error(RealRequestBlocked)
    end
  end

  it "would block the Zepto sandbox and live hosts" do
    expect(VCR.real_http_connections_allowed?).to be(false)

    [ZeptoHelpers::SANDBOX_URL, ZeptoHelpers::LIVE_URL].each do |url|
      expect(WebMock.net_connect_allowed_without_vcr?(URI(url))).to be_falsey, "#{url} is not blocked"
    end
  end

  # ZeptoClient::Api wraps every call in a bare `rescue`. RealRequestBlocked inherits
  # from Exception, not StandardError, so it gets through; this pins that down.
  it "is not swallowed by the client's rescue" do
    api = zepto_api
    api.base_url = unreachable

    expect { api.list_contacts }.to raise_error(RealRequestBlocked)
  end
end
