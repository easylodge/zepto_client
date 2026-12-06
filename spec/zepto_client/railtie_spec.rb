# lib/zepto_client.rb only requires the railtie when Rails is already loaded, which
# it isn't when the suite starts, so require it directly.
require "rails"
require "zepto_client/railtie"

RSpec.describe "ZeptoClient::Railtie" do
  it "registers with Rails as zepto_client" do
    expect(ZeptoClient::Railtie.superclass).to eq(Rails::Railtie)
    expect(ZeptoClient::Railtie.railtie_name).to eq("zepto_client")
  end
end
