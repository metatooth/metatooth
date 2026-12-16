# frozen_string_literal: true

require_relative '../spec_helper'

RSpec.describe AccessTokenRepo, '#replace' do
  let(:repo) { described_class.new(MAIN_CONTAINER) }
  let(:user) { Factory[:user] }
  let(:key) { Factory[:api_key] }

  it 'leaves exactly one active token when logins race' do
    results = Array.new(4) do
      Thread.new { repo.replace(user_id: user.id, api_key_id: key.id) }
    end.map(&:value)

    active = repo.query(user_id: user.id, api_key_id: key.id)
    expect(active.length).to eq 1
    # The surviving token is the one issued last, and its secret works.
    expect(results.count { |tok, secret| tok[:id] == active.first[:id] && active.first.authenticate(secret) })
      .to eq 1
  end
end
