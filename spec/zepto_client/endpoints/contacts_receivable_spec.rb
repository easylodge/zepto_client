RSpec.describe Endpoints::ContactsReceivable do
  subject(:api) { zepto_api }

  let(:contact_id) { "00000000-0000-4000-8000-000000000006" }

  describe "#create_receivable_contact", vcr: { cassette_name: "contacts_receivable/create" } do
    let(:body) { { name: "Test Payer", email: "payer@example.test" } }

    it "sends the name and email" do
      api.create_receivable_contact(body)

      expect(sent_params).to eq(as_sent(body))
    end

    it "returns the contact with its pending PayID" do
      response = api.create_receivable_contact(body)

      expect(response[:data]).to include(id: contact_id, type: "receivable")
      expect(response[:data][:payid_details]).to include(state: "pending")
    end
  end

  describe "#disable_receivable_contact", vcr: { cassette_name: "contacts_receivable/disable" } do
    it "disables the contact",
      pending: "Api#post needs a body, so a call with none raises ArgumentError; " \
               "the gem also can't parse Zepto's empty 204 response" do
      response = api.disable_receivable_contact(contact_id)

      expect(response[:errors]).to be_nil
    end
  end

  describe "#reactivate_receivable_contact" do
    it "reactivates the contact", vcr: { cassette_name: "contacts_receivable/activate" },
      pending: "Api#post needs a body, so a call with none raises ArgumentError; " \
               "the gem also can't parse Zepto's empty 204 response" do
      response = api.reactivate_receivable_contact(contact_id)

      expect(response[:errors]).to be_nil
    end

    it "returns Zepto's error when the contact isn't disabled",
      vcr: { cassette_name: "contacts_receivable/activate_not_disabled" },
      pending: "Api#post needs a body, so a call with none raises ArgumentError" do
      response = api.reactivate_receivable_contact(contact_id)

      expect(response).to eq(errors: "Contact must be 'disabled' but is 'active'")
    end
  end
end
