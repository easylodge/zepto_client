lib = File.expand_path('../lib', __FILE__)
$LOAD_PATH.unshift(lib) unless $LOAD_PATH.include?(lib)
require 'zepto_client/version'

Gem::Specification.new do |spec|
  spec.name          = "zepto_client"
  spec.version       = ZeptoClient::VERSION
  spec.authors       = ["Matt Clarke", "Jean le Roux"]
  spec.email         = ["matt.clarke85@gmail.com", "jeanlrx@gmail.com"]

  spec.summary       = %q{Zepto API client}
  spec.description   = %q{Rails gem to interact with the Zepto API}
  spec.homepage      = "https://github.com/easylodge/zepto_client"
  spec.license       = "MIT"
  spec.required_ruby_version = Gem::Requirement.new(">= 2.3.0")

  # Only what the gem needs at runtime. bin/ holds development scripts, not executables.
  spec.files         = Dir["lib/**/*.rb", "LICENSE.txt", "README.md"]
  spec.require_paths = ["lib", "lib/zepto_client"]

  spec.add_development_dependency "bundler"
  spec.add_development_dependency "rake"
  spec.add_development_dependency "rspec"
  spec.add_development_dependency "rspec-rails"
  spec.add_development_dependency "rails", "~> 7.1.4"
  spec.add_development_dependency "sqlite3", "~> 2.0.4"
  spec.add_development_dependency "pry"
  spec.add_development_dependency "webmock", "~> 3.0"
  spec.add_development_dependency "vcr", "~> 6.2"
  spec.add_development_dependency "simplecov", "~> 0.22"
  # spec.add_development_dependency 'shoulda-matchers'

  spec.add_dependency "httparty"
  spec.add_dependency "activesupport"

end
