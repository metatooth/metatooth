# frozen_string_literal: true

require_relative '../spec_helper'

RSpec.describe 'Request validation', type: :request do
  let(:key) { Factory[:api_key] }
  let(:key_str) { "#{key.id}:#{key.api_key}" }
  let(:user) { Factory[:user] }
  let(:headers) do
    access = Factory[:access_token, api_key_id: key.id, user_id: user.id]
    token = AccessTokenRepo.new(MAIN_CONTAINER).generate(access.id)
    { 'HTTP_AUTHORIZATION' =>
      "Metaspace-Token api_key=#{key_str}, access_token=#{user.id}:#{token}" }
  end

  describe 'POST /users/:uid/addresses' do
    let(:base) { { name: 'N', address1: '1 A St', city: 'B', state: 'MA' } }

    def create(extra)
      post "/users/#{user.id}/addresses", { data: base.merge(extra) }, headers
    end

    it 'accepts a 5 digit zip and a 4 digit zip4' do
      create(zip5: '01907', zip4: '2321')
      expect(last_response.status).to eq 201
    end

    it 'rejects a zip5 of the wrong length with a descriptive error' do
      create(zip5: '1234')
      expect(last_response.status).to eq 422
      expect(json_body['error']['invalid_params']).to eq(
        'zip5' => ['zip5 must_be_a_valid_zip5_code']
      )
    end

    it 'rejects a non-numeric zip4' do
      create(zip4: 'abcdef')
      expect(last_response.status).to eq 422
      expect(json_body['error']['invalid_params'].keys).to eq ['zip4']
    end

    it 'does not store the rejected address' do
      create(zip5: '1234')
      expect(MAIN_CONTAINER.relations[:addresses].count).to eq 0
    end
  end

  describe 'orders: timestamp fields' do
    let(:order) { Factory[:order, user_id: user.id] }

    OrderContract::TIMESTAMP_FIELDS.each do |field|
      context field.to_s do
        it 'rejects a value that is not a date and keeps the stored one' do
          put "/orders/#{order.id}", { data: { field => 'not-a-date' } }, headers

          expect(last_response.status).to eq 422
          expect(json_body['error']['invalid_params']).to eq(
            field.to_s => ["#{field} must_be_a_valid_date"]
          )
          expect(OrderRepo.new(MAIN_CONTAINER).by_id(order.id)[field])
            .to eq order[field]
        end

        it 'stores the submitted instant, whatever the server zone is' do
          put "/orders/#{order.id}",
              { data: { field => '2024-05-10 12:00:00 +0900' } }, headers

          expect(last_response.status).to eq 200
          stored = OrderRepo.new(MAIN_CONTAINER).by_id(order.id)[field]
          expect(stored).to eq Time.new(2024, 5, 10, 12, 0, 0, '+09:00')
        end
      end
    end

    it 'validates dates on creation too' do
      post '/orders', { data: { shipped_impression_kit_at: 'nope' } }, headers
      expect(last_response.status).to eq 422
      expect(MAIN_CONTAINER.relations[:orders].count).to eq 0
    end
  end
end
