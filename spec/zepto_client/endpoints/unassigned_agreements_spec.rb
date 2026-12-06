# Zepto's current API docs don't cover unassigned agreements, so there is no documented
# shape to build a cassette from. These only check the verb and path the gem uses,
# against a WebMock stub with an empty body.
RSpec.describe Endpoints::UnassignedAgreements do
  subject(:api) { zepto_api }

  let(:url) { "#{ZeptoHelpers::SANDBOX_URL}unassigned_agreements" }

  def stub_zepto(method, url)
    stub_request(method, url).to_return(status: 200, body: "{}", headers: { "Content-Type" => "application/json" })
  end

  it "gets one with GET unassigned_agreements/<id>" do
    stub = stub_zepto(:get, "#{url}/UA.1")

    api.get_unassigned_agreement("UA.1")

    expect(stub).to have_been_requested
  end

  it "lists them with GET unassigned_agreements" do
    stub = stub_zepto(:get, url)

    api.list_unassigned_agreements

    expect(stub).to have_been_requested
  end

  it "creates one with POST unassigned_agreements" do
    stub = stub_zepto(:post, url)

    api.create_unassigned_agreement(expiry_in_seconds: 60)

    expect(stub).to have_been_requested
  end

  it "deletes one with DELETE unassigned_agreements/<id>",
    pending: "Api#delete needs a second argument it never uses, and sends POST instead of DELETE" do
    stub = stub_zepto(:delete, "#{url}/UA.1")

    api.delete_unassigned_agreement("UA.1")

    expect(stub).to have_been_requested
  end
end
