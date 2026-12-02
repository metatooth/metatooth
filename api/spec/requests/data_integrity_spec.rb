# frozen_string_literal: true

require_relative '../spec_helper'

RSpec.describe 'Data integrity', type: :request do
  let(:key) { Factory[:api_key] }
  let(:key_str) { "#{key.id}:#{key.api_key}" }
  let(:client_headers) do
    { 'HTTP_AUTHORIZATION' => "Metaspace-Token api_key=#{key_str}" }
  end
  let(:plans) { MAIN_CONTAINER.relations[:plans] }
  let(:revisions) { MAIN_CONTAINER.relations[:revisions] }

  # One active token per user and API key, so build the headers once per user.
  def user_headers(user)
    @user_headers ||= {}
    @user_headers[user.id] ||= begin
      access = Factory[:access_token, api_key_id: key.id, user_id: user.id]
      token = AccessTokenRepo.new(MAIN_CONTAINER).generate(access.id)
      { 'HTTP_AUTHORIZATION' =>
        "Metaspace-Token api_key=#{key_str}, access_token=#{user.id}:#{token}" }
    end
  end

  describe 'POST /plans' do
    it 'creates the plan with its first revision' do
      post '/plans', { data: { name: 'P', location: 'a.org' } }, client_headers

      expect(last_response.status).to eq 201
      expect(plans.count).to eq 1
      expect(revisions.map { |r| r[:number] }).to eq [0]
    end

    it 'leaves no plan behind when the initial revision is invalid' do
      post '/plans', { data: { name: 'No location' } }, client_headers

      expect(last_response.status).to eq 422
      expect(plans.count).to eq 0
    end

    it 'rolls the plan back when the revision cannot be written' do
      allow_any_instance_of(RevisionRepo).to receive(:create)
        .and_raise(Sequel::DatabaseError, 'disk full')

      post '/plans', { data: { name: 'P', location: 'a.org' } }, client_headers

      expect(last_response.status).to eq 500
      expect(plans.count).to eq 0
      expect(revisions.count).to eq 0
    end
  end

  describe 'POST /plans/:pid/revisions' do
    let(:plan) { Factory[:plan] }

    it 'numbers successive revisions 0, 1, 2' do
      3.times do
        post "/plans/#{plan.locator}/revisions",
             { data: { location: 'x.org' } }, client_headers
        expect(last_response.status).to eq 201
      end

      expect(revisions.where(plan_id: plan.id).map { |r| r[:number] }.sort)
        .to eq [0, 1, 2]
    end

    it 'returns a Location that resolves to the new revision' do
      post "/plans/#{plan.locator}/revisions",
           { data: { location: 'x.org' } }, client_headers
      path = URI(last_response.headers['Location']).path

      get path, nil, client_headers
      expect(last_response.status).to eq 200
      expect(json_body['data']['location']).to eq 'x.org'
    end

    it 'rejects a revision without a location and creates nothing' do
      post "/plans/#{plan.locator}/revisions", { data: {} }, client_headers
      expect(last_response.status).to eq 422
      expect(revisions.count).to eq 0
    end
  end

  describe 'POST /products' do
    let(:user) { Factory[:user] }

    before do
      Mail::TestMailer.deliveries.clear
      post '/products', { data: { name: 'Guard' } }, user_headers(user)
    end

    it 'returns a Location that retrieves the product' do
      expect(last_response.status).to eq 201
      path = URI(last_response.headers['Location']).path
      expect(path).to eq "/products/#{json_body['data']['id']}"

      get path, nil, user_headers(user)
      expect(last_response.status).to eq 200
      expect(json_body['data']['name']).to eq 'Guard'
    end

    it 'e-mails the same working link' do
      id = json_body['data']['id']
      expect(Mail::TestMailer.deliveries.last.body.encoded)
        .to include("/products/#{id}")
    end
  end

  describe 'GET /assets date range' do
    let(:user) { Factory[:user] }
    let!(:noon) { Factory[:asset, created_at: DateTime.new(2024, 5, 10, 12)] }
    let!(:later) { Factory[:asset, created_at: DateTime.new(2024, 5, 12, 12)] }

    def ids(query)
      get "/assets?#{query}", nil, user_headers(user)
      expect(last_response.status).to eq 200
      json_body['data'].map { |a| a['id'] }
    end

    it 'includes an asset inside a one-day range' do
      expect(ids('from=2024-05-10T00:00:00&to=2024-05-11T00:00:00'))
        .to eq [noon.id]
    end

    it 'includes the final day of a wider range' do
      expect(ids('from=2024-05-09T00:00:00&to=2024-05-13T00:00:00'))
        .to match_array [noon.id, later.id]
    end

    it 'treats the upper bound as exclusive' do
      expect(ids('from=2024-05-09T00:00:00&to=2024-05-10T12:00:00'))
        .to eq []
    end
  end
end
