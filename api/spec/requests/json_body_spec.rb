# frozen_string_literal: true

require_relative '../spec_helper'

RSpec.describe 'JSON request bodies and error handling', type: :request do
  let(:key) { Factory[:api_key] }
  let(:key_str) { "#{key.id}:#{key.api_key}" }
  let(:client_headers) do
    { 'HTTP_AUTHORIZATION' => "Metaspace-Token api_key=#{key_str}" }
  end
  let(:json_headers) do
    client_headers.merge('CONTENT_TYPE' => 'application/json')
  end

  def user_headers(user, extra = {})
    access = Factory[:access_token, api_key_id: key.id, user_id: user.id]
    token = AccessTokenRepo.new(MAIN_CONTAINER).generate(access.id)
    { 'HTTP_AUTHORIZATION' =>
      "Metaspace-Token api_key=#{key_str}, access_token=#{user.id}:#{token}" }
      .merge(extra)
  end

  def post_json(path, body, headers = json_headers)
    post path, body.is_a?(String) ? body : body.to_json, headers
  end

  def put_json(path, body, headers = json_headers)
    put path, body.is_a?(String) ? body : body.to_json, headers
  end

  describe 'decoding application/json bodies' do
    it 'registers a user' do
      post_json '/users', data: { email: 'new@example.com', name: 'New',
                                  password: 'secret' }
      expect(last_response.status).to eq 201
      expect(json_body['data']['email']).to eq 'new@example.com'
    end

    it 'logs a user in' do
      user = Factory[:user]
      UserRepo.new(MAIN_CONTAINER).update(
        user.id, password_digest: BCrypt::Password.create('secret')
      )
      post_json '/access_tokens', data: { email: user.email,
                                          password: 'secret' }
      expect(last_response.status).to eq 201
      expect(json_body['data']['token']).to_not be_nil
    end

    it 'creates and updates a plan (PUT also carries :id in params)' do
      post_json '/plans', data: { name: 'Plan A', location: 'a.example.org' }
      expect(last_response.status).to eq 201
      locator = json_body['data']['locator']

      put_json "/plans/#{locator}", data: { name: 'Plan B' }
      expect(last_response.status).to eq 200
      expect(json_body['data']['name']).to eq 'Plan B'
    end

    it 'creates and updates an asset' do
      post_json '/assets', data: { url: 'https://x.test/a.png',
                                   mime_type: 'image/png', bucket: 'b' }
      expect(last_response.status).to eq 201
      locator = json_body['data']['locator']

      put_json "/assets/#{locator}", data: { url: 'https://x.test/b.png' }
      expect(last_response.status).to eq 200
      expect(json_body['data']['url']).to eq 'https://x.test/b.png'
    end

    it 'updates a revision from a JSON body' do
      plan = Factory[:plan]
      revision = Factory[:revision, plan_id: plan.id]
      put_json "/plans/#{plan.locator}/revisions/#{revision.locator}",
               data: { location: 'moved.example.org' }
      expect(last_response.status).to eq 200
      expect(RevisionRepo.new(MAIN_CONTAINER).by_id(revision.id)[:location])
        .to eq 'moved.example.org'
    end

    it 'creates products and orders for the authenticated user' do
      user = Factory[:user]
      headers = user_headers(user, 'CONTENT_TYPE' => 'application/json')
      post_json '/products', { data: { name: 'Guard' } }, headers
      expect(last_response.status).to eq 201

      post_json '/orders', { data: {} }, headers
      expect(last_response.status).to eq 200
      expect(json_body['data']['user_id']).to eq user.id
    end

    it 'accepts vendor +json media types and charset parameters' do
      post '/users',
           { data: { email: 'v@example.com', name: 'V', password: 'x' } }.to_json,
           client_headers.merge('CONTENT_TYPE' =>
                                'application/vnd.metaspace.v1+json; charset=utf-8')
      expect(last_response.status).to eq 201
    end

    it 'lets route captures win over body keys' do
      plan = Factory[:plan]
      put_json "/plans/#{plan.locator}", id: 'someone-else', data: { name: 'N' }
      expect(last_response.status).to eq 200
      expect(json_body['data']['locator']).to eq plan.locator
    end

    it 'still accepts form-encoded bodies' do
      post '/users', { data: { email: 'f@example.com', name: 'F',
                               password: 'x' } }, client_headers
      expect(last_response.status).to eq 201
    end
  end

  describe 'malformed bodies' do
    it 'returns 400 for invalid JSON' do
      post_json '/users', '{"data": '
      expect(last_response.status).to eq 400
      expect(json_body['error']['message']).to match(/not valid JSON/)
    end

    it 'returns 400 when the body is not an object' do
      post_json '/users', '[1, 2]'
      expect(last_response.status).to eq 400
    end

    it 'returns 400 when data is not an object' do
      post_json '/users', data: 'nope'
      expect(last_response.status).to eq 400
    end

    it 'returns 401, not 400, to an unauthenticated caller' do
      post '/users', '{bad', 'CONTENT_TYPE' => 'application/json'
      expect(last_response.status).to eq 401
    end
  end

  describe 'missing bodies' do
    it 'rejects registration with no data as 422' do
      post '/users', nil, client_headers
      expect(last_response.status).to eq 422
    end

    it 'rejects login with no credentials as 422' do
      post '/access_tokens', nil, client_headers
      expect(last_response.status).to eq 422
      expect(json_body['error']['invalid_params'])
        .to eq ['email must be present', 'password must be present']
    end

    it 'rejects a plan with no data as 422' do
      post '/plans', nil, client_headers
      expect(last_response.status).to eq 422
    end

    it 'treats an order update with no data as a no-op' do
      user = Factory[:user]
      order = Factory[:order, user_id: user.id]
      put "/orders/#{order.id}", nil, user_headers(user)
      expect(last_response.status).to eq 200
    end
  end

  describe 'bad query parameters' do
    let(:user) { Factory[:user] }

    %w[/orders /plans /assets].each do |path|
      it "returns 400 for an invalid from on GET #{path}" do
        get "#{path}?from=not-a-date", nil, user_headers(user)
        expect(last_response.status).to eq 400
      end
    end
  end

  describe 'error statuses' do
    let(:user) { Factory[:user] }

    it 'returns 404 for a missing record' do
      get '/orders/999999', nil, user_headers(user)
      expect(last_response.status).to eq 404
    end

    it 'returns 404 for an id that cannot name a record' do
      get '/orders/abc', nil, user_headers(user)
      expect(last_response.status).to eq 404
    end

    it 'returns 404 for an unknown route' do
      get '/nope', nil, client_headers
      expect(last_response.status).to eq 404
    end

    it 'returns 500, not 404, for an unexpected failure' do
      allow_any_instance_of(OrderRepo).to receive(:by_id)
        .and_raise(Sequel::DatabaseConnectionError, 'db is down')
      get '/orders/1', nil, user_headers(user)
      expect(last_response.status).to eq 500
      expect(json_body['error']['message']).to eq 'Internal server error.'
    end

    it 'does not leak exception details in a 500' do
      allow_any_instance_of(OrderRepo).to receive(:by_id)
        .and_raise(StandardError, 'secret internals')
      get '/orders/1', nil, user_headers(user)
      expect(last_response.status).to eq 500
      expect(last_response.body).to_not include('secret internals')
    end

    it 'returns 500 when a lookup matches more than one record' do
      # The unique index makes real duplicates impossible; simulate the fault.
      allow_any_instance_of(PlanRepo).to receive(:plan_with_revisions)
        .and_raise(ROM::TupleCountMismatchError,
                   'The relation consists of more than one tuple')
      get '/plans/anything', nil, client_headers
      expect(last_response.status).to eq 500
    end

    it 'returns 422 for an unparseable date value' do
      user = Factory[:user]
      order = Factory[:order, user_id: user.id]
      put "/orders/#{order.id}",
          { data: { shipped_impression_kit_at: 'not-a-date' } },
          user_headers(user)
      expect(last_response.status).to eq 422
      expect(json_body['error']['invalid_params']).to eq(
        'shipped_impression_kit_at' =>
          ['shipped_impression_kit_at must_be_a_valid_date']
      )
    end
  end
end
