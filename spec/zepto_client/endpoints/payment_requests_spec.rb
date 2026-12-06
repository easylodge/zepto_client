RSpec.describe Endpoints::PaymentRequests do
  subject(:api) { zepto_api }

  describe "#create_payment_request" do
    # The body PaymentProvider::Zepto#create_payment_request sends from the app.
    let(:body) do
      {
        authoriser_contact_id: "00000000-0000-4000-8000-000000000003",
        description: "Repayment",
        matures_at: "2026-01-01T00:00:00Z",
        amount: 12_345
      }
    end

    context "when Zepto accepts it", vcr: { cassette_name: "payment_requests/create" } do
      it "sends the contact, description, maturity date and amount in cents" do
        api.create_payment_request(body)

        expect(sent_params).to eq(as_sent(body))
      end

      it "returns the payment request reference" do
        response = api.create_payment_request(body)

        expect(response[:data]).to include(ref: "PR.1", authoriser_contact_id: body[:authoriser_contact_id])
      end

      # Without a key, a retry after a timeout creates a second payment request and the
      # borrower is debited twice. Zepto keeps keys for 24 hours and answers a reused one
      # with 409.
      it "sends an Idempotency-Key header",
        pending: "the gem sends no Idempotency-Key; Zepto's docs say it is required on this endpoint" do
        api.create_payment_request(body)

        expect(sent_request.headers).to include("Idempotency-Key" => a_string_matching(/\A.{1,256}\z/))
      end
    end

    context "when the contact has no valid agreement", vcr: { cassette_name: "payment_requests/create_no_agreement" } do
      it "returns Zepto's error" do
        response = api.create_payment_request(body)

        expect(response).to eq(errors: "Authoriser contact has no valid agreement")
      end
    end
  end

  describe "#get_payment_request", vcr: { cassette_name: "payment_requests/get" } do
    it "returns the payment request" do
      response = api.get_payment_request("PR.1")

      expect(response[:data]).to include(ref: "PR.1", credit_ref: "CR.1")
    end
  end

  describe "#cancel_payment_request", vcr: { cassette_name: "payment_requests/cancel" } do
    it "cancels the payment request",
      pending: "Api#delete needs a second argument it never uses, sends POST instead of DELETE, " \
               "and can't parse Zepto's empty 204 response" do
      response = api.cancel_payment_request("PR.1")

      expect(response[:errors]).to be_nil
    end
  end

  describe "#list_collections", vcr: { cassette_name: "payment_requests/list_collections" } do
    it "returns the direct debit payment requests" do
      response = api.list_collections

      expect(response[:data].map { |request| request[:ref] }).to eq(["PR.1", "PR.2"])
    end
  end

  describe "#list_receivables", vcr: { cassette_name: "payment_requests/list_receivables" } do
    it "returns the inbound payments" do
      response = api.list_receivables

      expect(response[:data].map { |request| request[:ref] }).to eq(["PR.3"])
    end
  end
end
