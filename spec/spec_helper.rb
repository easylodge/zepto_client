require "bundler/setup"
require "zepto_client"
# Stubs HTTP for the whole suite. The gem moves real money through Zepto, so no
# spec may ever make a real request, to the sandbox or to live.
require "webmock/rspec"

# Any request that isn't stubbed raises WebMock::NetConnectNotAllowedError instead of
# being sent. Localhost is blocked too.
WebMock.disable_net_connect!

RSpec.configure do |config|
  # Enable flags like --only-failures and --next-failure
  config.example_status_persistence_file_path = ".rspec_status"

  # Disable RSpec exposing methods globally on `Module` and `main`
  config.disable_monkey_patching!
  config.run_all_when_everything_filtered = true
  config.filter_run :focus
  config.order = :random
  config.expect_with :rspec do |c|
    c.syntax = :expect
  end
end
