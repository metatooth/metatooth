# frozen_string_literal: true

require 'dry-validation'
require 'rack/accept'
require 'rom'
require 'rom-sql'
require 'sinatra'

# The Sinatra application
class App < Sinatra::Base
  set :app_file, __FILE__
end

Dir.glob(File.join(__dir__, 'app/**/*.rb')).each do |f|
  require f
end

configuration = ROM::Configuration.new(:sql, ENV.fetch('DATABASE_URL', nil))
configuration.register_relation(AccessTokens, Addresses, ApiKeys, Assets)
configuration.register_relation(OrderItems, Orders, Plans, Products, Revisions)
configuration.register_relation(Users)

MAIN_CONTAINER = ROM.container(configuration)
