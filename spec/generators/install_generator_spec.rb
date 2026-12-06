require "rails/generators"
require "tmpdir"
require "generators/zepto_client/install_generator"

RSpec.describe ZeptoClient::Generators::InstallGenerator do
  around do |example|
    Dir.mktmpdir("zepto_client_generator") do |dir|
      @destination = dir
      example.run
    end
  end

  def run_generator
    described_class.start(["--quiet"], destination_root: @destination)
    Dir[File.join(@destination, "db/migrate/*.rb")]
  end

  it "copies the migration for zepto_payment_requests into db/migrate" do
    migrations = run_generator

    template = File.expand_path("../../lib/generators/templates/create_zepto_payment_request.rb", __dir__)
    expect(migrations.size).to eq(1)
    expect(File.read(migrations.first)).to eq(File.read(template))
  end

  it "timestamps the migration file name" do
    migration = run_generator.first

    expect(File.basename(migration)).to match(/\A\d{14}_create_zepto_payment_request\.rb\z/)
  end
end
