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

    # Zepto answered these, so "Failed to connect" is the wrong report: callers treat it
    # as "not sent". The examples check for an error that isn't that message.
    it "reports an empty 401 as an error, not a failure to connect",
      pending: "the gem calls deep_symbolize_keys on the empty body; its bare rescue reports a failure to connect" do
      stub_response(status: 401, body: "")

      expect(zepto_api.list_contacts[:errors]).to be_present.and(not_eq_connection_failure)
    end

    it "reports an HTML error page as an error, not a failure to connect",
      pending: "the gem calls deep_symbolize_keys on the HTML string; its bare rescue reports a failure to connect" do
      stub_response(status: 502, body: "<html>Bad Gateway</html>", headers: { "Content-Type" => "text/html" })

      expect(zepto_api.list_contacts[:errors]).to be_present.and(not_eq_connection_failure)
    end

    # The request was never sent, so "Failed to connect" is right.
    it "reports a failure to connect when the connection can't be opened" do
      stub_request(:get, url).to_raise(Net::OpenTimeout)

      expect(zepto_api.list_contacts[:errors]).to start_with("Failed to connect to Zepto")
    end

    # The request went out and Zepto may have acted on it. Reporting "Failed to connect"
    # is what lets a payment request be sent again and the borrower debited twice.
    it "doesn't report a read timeout as a failure to connect",
      pending: "the gem's bare rescue reports a read timeout as a failure to connect" do
      stub_request(:get, url).to_raise(Net::ReadTimeout)

      expect(zepto_api.list_contacts[:errors]).to be_present.and(not_eq_connection_failure)
    end

    def not_eq_connection_failure
      satisfy("not be \"Failed to connect to Zepto\"") { |errors| errors != "Failed to connect to Zepto" }
    end
  end

  # The same failures on the write paths the app uses. Each verb has its own rescue.
  describe "failures on a payment request (POST)" do
    let(:payment_requests_url) { "#{ZeptoHelpers::SANDBOX_URL}payment_requests" }
    let(:body) { { authoriser_contact_id: "00000000-0000-4000-8000-000000000003", amount: 12_345 } }

    it "reports a failure to connect when the connection can't be opened" do
      stub_request(:post, payment_requests_url).to_raise(Net::OpenTimeout)

      expect(zepto_api.create_payment_request(body)[:errors]).to start_with("Failed to connect to Zepto")
    end

    # The case behind the double debit: Zepto may have created the payment request, the
    # app reads "Failed to connect", deletes its record and sends it again.
    it "doesn't report a read timeout as a failure to connect",
      pending: "the gem's bare rescue reports a read timeout as a failure to connect" do
      stub_request(:post, payment_requests_url).to_raise(Net::ReadTimeout)

      expect(zepto_api.create_payment_request(body)[:errors]).to be_present.and(
        satisfy { |errors| errors != "Failed to connect to Zepto" }
      )
    end
  end

  describe "failures on a bank details update (PATCH)" do
    let(:contact_url) { "#{ZeptoHelpers::SANDBOX_URL}contacts/00000000-0000-4000-8000-000000000003" }

    it "reports a failure to connect when the connection can't be opened" do
      stub_request(:patch, contact_url).to_raise(Net::OpenTimeout)

      response = zepto_api.update_contact("00000000-0000-4000-8000-000000000003", branch_code: "654321")

      expect(response[:errors]).to start_with("Failed to connect to Zepto")
    end
  end
end
