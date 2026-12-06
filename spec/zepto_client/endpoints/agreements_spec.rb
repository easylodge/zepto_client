RSpec.describe Endpoints::Agreements do
  subject(:api) { zepto_api }

  describe "#get_agreement", vcr: { cassette_name: "agreements/get" } do
    it "returns the agreement" do
      response = api.get_agreement("A.1")

      expect(response[:data]).to include(ref: "A.1", status: "accepted")
    end
  end

  describe "#list_agreements" do
    it "returns the outgoing agreements", vcr: { cassette_name: "agreements/list_outgoing" } do
      response = api.list_agreements

      expect(response[:data].map { |agreement| agreement[:ref] }).to eq(["A.1", "A.2"])
    end

    it "filters by status", vcr: { cassette_name: "agreements/list_outgoing_accepted" },
      pending: "list_agreements accepts a query but never sends it; the guard blocks the unfiltered GET " \
               "because the cassette only has ?status=accepted" do
      response = api.list_agreements(status: "accepted")

      expect(response[:data].map { |agreement| agreement[:ref] }).to eq(["A.1"])
    end
  end

  describe "#cancel_agreement", vcr: { cassette_name: "agreements/cancel" } do
    it "cancels the agreement",
      pending: "Api#delete needs a second argument it never uses, sends POST instead of DELETE, " \
               "and can't parse Zepto's empty 204 response" do
      response = api.cancel_agreement("A.1")

      expect(response[:errors]).to be_nil
    end
  end

  describe "#create_kyc_agreement" do
    # The payload PaymentProvider::Zepto#create_kyc_agreement sends from the app.
    let(:payload) do
      {
        authoriser: {
          name: "Test Borrower",
          email: "borrower@example.test",
          bank_account: { branch_code: "123456", account_number: "12345678" }
        },
        terms: {
          per_payout: { min_amount: nil, max_amount: nil },
          per_frequency: { days: nil, max_amount: nil }
        },
        metadata: { loan_id: 1 }
      }
    end

    context "when Zepto accepts it", vcr: { cassette_name: "agreements/create_kyc" } do
      it "sends the authoriser, terms and metadata" do
        api.create_kyc_agreement(payload)

        expect(sent_params).to eq(as_sent(payload))
      end

      it "returns the agreement" do
        response = api.create_kyc_agreement(payload)

        expect(response[:data]).to include(ref: "A.1", status: "accepted", contact_id: a_kind_of(String))
      end
    end

    context "when Zepto rejects it", vcr: { cassette_name: "agreements/create_kyc_missing_name" } do
      it "returns Zepto's error" do
        payload[:authoriser].delete(:name)

        response = api.create_kyc_agreement(payload)

        expect(response).to eq(errors: "Missing 'authoriser.name' value")
      end
    end
  end
end
