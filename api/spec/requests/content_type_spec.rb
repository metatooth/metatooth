# frozen_string_literal: true

require_relative '../spec_helper'

RSpec.describe 'Response content types', type: :request do
  it 'serves JSON bodies as application/json' do
    get '/version'
    expect(last_response.content_type).to start_with 'application/json'
  end

  it 'serves JSON error bodies as application/json' do
    get '/assets'
    expect(last_response.status).to eq 401
    expect(last_response.content_type).to start_with 'application/json'
  end

  it 'serves the plain-text health check as text/plain' do
    get '/'
    expect(last_response.content_type).to start_with 'text/plain'
  end
end
