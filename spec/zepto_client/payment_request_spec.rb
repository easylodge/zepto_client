RSpec.describe ZeptoClient::PaymentRequest do
  it "is stored in zepto_payment_requests" do
    expect(described_class.table_name).to eq("zepto_payment_requests")
  end

  it "saves with a repayment" do
    request = described_class.create!(repayment_id: 1, status: "pending", payment_reference: "PR.1")

    expect(request.reload).to have_attributes(repayment_id: 1, status: "pending", payment_reference: "PR.1")
  end

  it "needs a repayment" do
    request = described_class.new(status: "pending")

    expect(request).not_to be_valid
    expect(request.errors[:repayment_id]).to include("can't be blank")
  end

  it "describes itself" do
    expect(described_class.new.to_s).to eq("Zepto payment request")
  end

  # An example of the body Zepto takes on POST payment_requests, kept on the model.
  it "has an example payment request body with the fields Zepto documents" do
    expect(described_class.new.schema.keys).to contain_exactly(
      :description, :matures_at, :amount, :authoriser_contact_id, :your_bank_account_id, :metadata
    )
  end

  describe "install migration" do
    let(:template) { File.expand_path("../../lib/generators/templates/create_zepto_payment_request.rb", __dir__) }

    it "loads on this Rails version, under the class name its file name implies",
      pending: "the template inherits from ActiveRecord::Migration with no version and is named " \
               "CreateZeptoClientPaymentRequest, not CreateZeptoPaymentRequest" do
      load template

      expect(Object.const_get(:CreateZeptoPaymentRequest).superclass).to be < ActiveRecord::Migration
    end
  end
end
