# frozen_string_literal: true

ENV['RACK_ENV'] = 'test'

require 'dry-validation-matchers'
require 'pry-remote'
require 'rack/test'
require 'rom-factory'
require 'rspec'
require 'uri'

# DbCleaner truncates every table, so the suite must never run against the
# inherited DATABASE_URL. Require an explicit, clearly named test database
# (CI provisions a throwaway one, so only the name check is skipped there).
test_url = ENV.fetch('TEST_DATABASE_URL', nil)
abort 'TEST_DATABASE_URL must be set to a test database.' if test_url.to_s.empty?

test_db = URI.parse(test_url).path.to_s.delete_prefix('/')
unless ENV['CI'] || test_db.end_with?('_test')
  abort "Refusing to run specs against '#{test_db}': database name must end in _test."
end

ENV['DATABASE_URL'] = test_url
ENV['TRUSTED_REDIRECT_ORIGINS'] = 'http://example.com,https://app.example'

require_relative '../init'

# Hashing at production cost dominates the run time of the specs.
BCrypt::Engine.cost = BCrypt::Engine::MIN_COST

Factory = ROM::Factory.configure do |config|
  config.rom = MAIN_CONTAINER
end

Dir["#{File.dirname(__FILE__)}/support/factories/*.rb"].each do |file|
  require file
end

# Truncates every application table through the ROM gateway's Sequel
# connection (the app has no ActiveRecord connection).
module DbCleaner
  def self.clean
    db = MAIN_CONTAINER.gateways[:default].connection
    tables = db.tables.map { |t| db.literal(t) }
    return if tables.empty?

    db.run("TRUNCATE #{tables.join(', ')} RESTART IDENTITY CASCADE")
  end
end

# RSpec Helpers
module Helpers
  def json_body
    JSON.parse(last_response.body)
  end
end

# RSpec Mixins
module RSpecMixin
  include Rack::Test::Methods
  def app
    App
  end
end

RSpec::Matchers.define(:redirect_to) do |url|
  match do |response|
    location = response.headers['Location']
    uri = URI.parse(location) if location
    response.status.to_s[0] == '3' && uri.to_s == url
  end
end

RSpec.configure do |config|
  Pony.override_options = { via: :test }

  config.include Helpers
  config.include Rack::Test::Methods
  config.include RSpecMixin

  config.before(:each) do
    header 'Accept', 'application/vnd.metaspace.v1+json'
  end

  config.before(:suite) { DbCleaner.clean }

  config.around(:each) do |example|
    example.run
  ensure
    DbCleaner.clean
  end
end
