require "bundler/setup"
require "zepto_client"
# Stubs HTTP for the whole suite. The gem moves real money through Zepto, so no
# spec may ever make a real request, to the sandbox or to live.
require "webmock/rspec"

# Any request that isn't stubbed raises WebMock::NetConnectNotAllowedError instead of
# being sent. Localhost is blocked too. Once VCR is loaded it takes over this decision
# (see spec/support/vcr.rb); this still applies whenever VCR is turned off.
WebMock.disable_net_connect!

Dir[File.join(__dir__, "support", "**", "*.rb")].sort.each { |file| require file }

RSpec.configure do |config|
  # Enable flags like --only-failures and --next-failure
  config.example_status_persistence_file_path = ".rspec_status"

  # Disable RSpec exposing methods globally on `Module` and `main`
  config.disable_monkey_patching!
  # `fit` / `focus: true` narrows a local run. Never on CI: a stray one committed
  # would run a single example and report the suite green.
  config.filter_run_when_matching :focus unless ENV["CI"]
  config.order = :random
  config.expect_with :rspec do |c|
    c.syntax = :expect
  end
end
