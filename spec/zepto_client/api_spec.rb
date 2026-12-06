RSpec.describe ZeptoClient::Api do
  let(:url) { "#{ZeptoHelpers::SANDBOX_URL}contacts" }

  describe "#initialize" do
    it "uses the sandbox by default" do
      expect(described_class.new(token: "x").base_url).to eq(ZeptoHelpers::SANDBOX_URL)
    end

    it "uses live only when asked" do
      expect(described_class.new(token: "x", live: true).base_url).to eq(ZeptoHelpers::LIVE_URL)
    end
  end

  describe "authentication" do
    it "sends the token as a bearer token" do
      stub = stub_request(:get, url).with(headers: { "Authorization" => "Bearer #{ZeptoHelpers::TEST_TOKEN}" })
        .to_return(status: 200, body: '{"data":[]}', headers: { "Content-Type" => "application/json" })

      zepto_api.list_contacts

      expect(stub).to have_been_requested
    end

    it "uses a token changed after the first call",
      pending: "the Authorization header is memoised on first use, so a new token is ignored" do
      stub_request(:get, url).to_return(status: 200, body: '{"data":[]}', headers: { "Content-Type" => "application/json" })
      api = zepto_api
      api.list_contacts

      api.token = "rotated-token"
      api.list_contacts

      expect(a_request(:get, url).with(headers: { "Authorization" => "Bearer rotated-token" })).to have_been_made
    end
  end

  # Zepto's docs: "Data is sent and received as JSON. Clients should include the
  # Accepts: application/json header." The gem sends a form today, and production
  # accepts it, so whether to switch is still to be decided.
  describe "request encoding" do
    it "sends JSON",
      pending: "the gem form-encodes bodies and sends no Content-Type or Accept header" do
      stub_request(:post, "#{url}/receivable").to_return(status: 201, body: '{"data":{}}', headers: { "Content-Type" => "application/json" })

      zepto_api.create_receivable_contact(name: "Test Payer", email: "payer@example.test")

      expect(sent_request.headers).to include("Content-Type" => "application/json", "Accept" => "application/json")
      expect(sent_request.body).to eq('{"name":"Test Payer","email":"payer@example.test"}')
    end
  end

  describe "responses" do
    def stub_response(**response)
      stub_request(:get, url).to_return(**response)
    end

    it "symbolizes the keys of a JSON body" do
      stub_response(status: 200, body: '{"data":[{"bank_account":{"branch_code":"123456"}}]}',
        headers: { "Content-Type" => "application/json" })

      expect(zepto_api.list_contacts).to eq(data: [{ bank_account: { branch_code: "123456" } }])
    end

    # The Payments error shape in Zepto's docs: an array of { code, title, detail }.
    it "passes an array of errors through" do
      stub_response(status: 401, body: '{"errors":[{"code":"ZIS08","title":"Unauthorised","detail":"Invalid token"}]}',
        headers: { "Content-Type" => "application/json" })

      expect(zepto_api.list_contacts[:errors]).to eq([{ code: "ZIS08", title: "Unauthorised", detail: "Invalid token" }])
    end

    it "treats an empty 204 as success",
      pending: "the gem calls deep_symbolize_keys on nil and reports the success as a failure to connect" do
      stub_response(status: 204, body: "")

      expect(zepto_api.list_contacts[:errors]).to be_nil
    end

    it "returns an error for a failure status without an errors key",
      pending: "the gem never checks the HTTP status, so this reads as success" do
      stub_response(status: 403, body: '{"message":"Forbidden"}', headers: { "Content-Type" => "application/json" })

      expect(zepto_api.list_contacts[:errors]).to be_present
    end

    it "returns an error for an empty 401" do
      stub_response(status: 401, body: "")

      expect(zepto_api.list_contacts[:errors]).to be_present
    end

    it "returns an error for an HTML error page" do
      stub_response(status: 502, body: "<html>Bad Gateway</html>", headers: { "Content-Type" => "text/html" })

      expect(zepto_api.list_contacts[:errors]).to be_present
    end

    it "returns an error when the connection can't be opened" do
      stub_request(:get, url).to_raise(Net::OpenTimeout)

      expect(zepto_api.list_contacts[:errors]).to be_present
    end

    it "returns an error when Zepto doesn't answer in time" do
      stub_request(:get, url).to_raise(Net::ReadTimeout)

      expect(zepto_api.list_contacts[:errors]).to be_present
    end
  end
end
