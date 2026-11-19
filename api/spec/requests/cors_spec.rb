# frozen_string_literal: true

require_relative '../spec_helper'

RSpec.describe 'CORS', type: :request do
  let(:preflight) do
    { 'HTTP_ORIGIN' => 'https://app.example.org',
      'HTTP_ACCESS_CONTROL_REQUEST_METHOD' => 'PUT',
      'HTTP_ACCESS_CONTROL_REQUEST_HEADERS' => 'authorization,content-type' }
  end

  {
    '/users/1/addresses' => %w[GET POST],
    '/users/1/addresses/2' => %w[GET PUT DELETE],
    '/password_resets' => %w[POST],
    '/password_resets/sometoken' => %w[GET PUT]
  }.each do |path, methods|
    it "answers an unauthenticated preflight for #{path}" do
      options path, nil, preflight

      expect(last_response.status).to eq 200
      expect(last_response.headers['Access-Control-Allow-Origin']).to eq '*'
      allowed = last_response.headers['Access-Control-Allow-Methods']
      methods.each { |m| expect(allowed).to include(m) }
      expect(last_response.headers['Access-Control-Allow-Headers'])
        .to include('Content-Type')
    end
  end

  it 'allows Authorization on the address preflights' do
    options '/users/1/addresses', nil, preflight
    expect(last_response.headers['Access-Control-Allow-Headers'])
      .to include('Authorization')
  end

  describe 'actual responses' do
    let(:user) { Factory[:user] }

    it 'carry the allow-origin header on public password-reset routes' do
      post '/password_resets',
           data: { email: user.email,
                   reset_password_redirect_url: 'http://example.com' }
      expect(last_response.status).to eq 204
      expect(last_response.headers['Access-Control-Allow-Origin']).to eq '*'
    end

    it 'carry it on a password-reset error' do
      put '/password_resets/nope', data: { password: 'x' }
      expect(last_response.status).to eq 404
      expect(last_response.headers['Access-Control-Allow-Origin']).to eq '*'
    end

    it 'carry it on a 401 so browsers can read the error' do
      get '/users'
      expect(last_response.status).to eq 401
      expect(last_response.headers['Access-Control-Allow-Origin']).to eq '*'
    end
  end
end
