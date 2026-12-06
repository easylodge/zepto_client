RSpec.describe Endpoints::Contacts do
  subject(:api) { zepto_api }

  let(:contact_id) { "00000000-0000-4000-8000-000000000003" }

  describe "#create_contact", vcr: { cassette_name: "contacts/create_anyone" } do
    it "adds an Anyone contact",
      pending: "create_contact takes an id and posts to contacts/<id>; Zepto's endpoint is POST contacts/anyone" do
      body = { name: "Test Borrower", email: "borrower@example.test", branch_code: "123456", account_number: "12345678" }

      response = api.create_contact(body)

      expect(response[:data]).to include(id: contact_id, type: "anyone")
    end
  end

  describe "#list_contacts", vcr: { cassette_name: "contacts/list" } do
    it "returns the contacts" do
      response = api.list_contacts

      expect(response[:data].map { |contact| contact[:name] }).to eq(["Test Borrower", "Second Borrower"])
    end
  end

  describe "#delete_contact", vcr: { cassette_name: "contacts/remove" } do
    it "removes the contact",
      pending: "delete_contact sends GET, which the guard blocks because the cassette only has the DELETE; " \
               "once it sends DELETE, the gem still can't parse Zepto's empty 204 response" do
      response = api.delete_contact(contact_id)

      expect(response[:errors]).to be_nil
    end
  end

  describe "#update_contact", vcr: { cassette_name: "contacts/update" } do
    # The body PaymentProvider::Zepto#update_bank_details sends from the app.
    let(:body) { { branch_code: "654321", account_number: "87654321" } }

    it "sends the new bank details" do
      api.update_contact(contact_id, body)

      expect(sent_params).to eq(as_sent(body))
    end

    it "returns the updated contact" do
      response = api.update_contact(contact_id, body)

      expect(response[:data][:bank_account]).to include(branch_code: "654321", account_number: "87654321")
    end
  end
end
