# frozen_string_literal: true

require_relative '../spec_helper'
require 'puma'
require 'puma/configuration'

# preload_app! makes the master open a PostgreSQL connection while loading the
# app. Workers forked from it would share that socket, so the config closes it
# in before_fork.
RSpec.describe 'config/puma.rb' do
  let(:config) do
    path = File.expand_path('../../config/puma.rb', __dir__)
    Puma::Configuration.new(config_files: [path]).tap(&:load)
  end
  let(:connection) { MAIN_CONTAINER.gateways[:default].connection }

  it 'preloads the app and registers a before_fork hook' do
    expect(config.options[:preload_app]).to be true
    expect(config.options[:before_fork]).to_not be_empty
  end

  it 'closes the master\'s database connections before forking' do
    MAIN_CONTAINER.relations[:users].count # make sure a connection is open
    expect(connection.pool.size).to be > 0

    config.options[:before_fork].each(&:call)

    expect(connection.pool.size).to eq 0
  end

  it 'reconnects lazily afterwards' do
    config.options[:before_fork].each(&:call)

    expect(MAIN_CONTAINER.relations[:users].count).to be_a Integer
  end
end
