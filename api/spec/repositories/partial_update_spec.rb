# frozen_string_literal: true

require_relative '../spec_helper'

# A partial update must change only the columns it is given. The relations'
# insert-time defaults (locator, tokens, type, created_at, ...) must not be
# re-applied.
RSpec.describe PartialUpdate do
  def row(relation, id)
    MAIN_CONTAINER.relations[relation].where(id:).one
  end

  describe UserRepo do
    let(:repo) { UserRepo.new(MAIN_CONTAINER) }
    let(:user) do
      Factory[:user, type: 'Admin', locator: 'beef',
                     confirmation_token: 'abc123', confirmed_at: nil]
    end

    it 'keeps type, locator and tokens when updating one column' do
      repo.update(user.id, reset_password_sent_at: Time.now)

      after = row(:users, user.id)
      expect(after[:type]).to eq 'Admin'
      expect(after[:locator]).to eq 'beef'
      expect(after[:confirmation_token]).to eq 'abc123'
      expect(after[:email]).to eq user.email
      expect(after[:reset_password_sent_at]).to_not be_nil
    end

    it 'keeps the admin type through each partial operation' do
      repo.init_password_reset(user.id, 'http://example.com')
      token = row(:users, user.id)[:reset_password_token]
      repo.complete_password_reset(token, 'new_password', 3600)
      repo.delete(user.id)

      expect(row(:users, user.id)[:type]).to eq 'Admin'
    end

    it 'keeps created_at and refreshes updated_at' do
      before = row(:users, user.id)
      repo.update(user.id, name: 'Renamed')
      after = row(:users, user.id)

      expect(after[:created_at]).to eq before[:created_at]
      expect(after[:updated_at]).to be > before[:updated_at]
      expect(after[:name]).to eq 'Renamed'
    end

    it 'does not undelete a soft-deleted user' do
      repo.delete(user.id)
      repo.update(user.id, name: 'Still deleted')

      expect(row(:users, user.id)[:deleted]).to be true
    end

    it 'returns the updated row' do
      updated = repo.update(user.id, name: 'Renamed')
      expect(updated[:id]).to eq user.id
      expect(updated[:name]).to eq 'Renamed'
    end

    it 'ignores unknown columns and the primary key' do
      repo.update(user.id, role: 'admin', id: user.id + 100, name: 'Ok')

      expect(row(:users, user.id)[:name]).to eq 'Ok'
      expect(row(:users, user.id + 100)).to be_nil
    end

    it 'accepts string keys and an empty change set' do
      expect { repo.update(user.id, 'name' => 'Str') }.to_not raise_error
      expect(row(:users, user.id)[:name]).to eq 'Str'
      expect(repo.update(user.id, {})[:id]).to eq user.id
    end
  end

  describe 'locators' do
    it 'keeps a plan locator when it is renamed' do
      plan = Factory[:plan, locator: 'cafe']
      PlanRepo.new(MAIN_CONTAINER).update(plan.id, name: 'renamed')
      expect(row(:plans, plan.id)[:locator]).to eq 'cafe'
    end

    it 'keeps a revision locator when it is edited' do
      revision = Factory[:revision, locator: 'f00d']
      RevisionRepo.new(MAIN_CONTAINER).update(revision.id, location: 'x.org')
      expect(row(:revisions, revision.id)[:locator]).to eq 'f00d'
    end

    it 'keeps an asset locator when it is edited' do
      asset = Factory[:asset, locator: 'd00d']
      AssetRepo.new(MAIN_CONTAINER).update(asset.id, url: 'https://x.test/a')
      expect(row(:assets, asset.id)[:locator]).to eq 'd00d'
    end

    it 'keeps a product locator when it is edited' do
      product = Factory[:product, locator: 'abcd']
      ProductRepo.new(MAIN_CONTAINER).update(product.id, name: 'renamed')
      expect(row(:products, product.id)[:locator]).to eq 'abcd'
    end
  end

  describe 'other repositories' do
    it 'updates an order without touching its other columns' do
      user = Factory[:user]
      address = Factory[:address, user_id: user.id]
      order = Factory[:order, user_id: user.id, bill_id: address.id,
                              ship_id: address.id, locator: 'a1b2']
      OrderRepo.new(MAIN_CONTAINER).update(order.id, status: 'shipped')

      after = row(:orders, order.id)
      expect(after[:status]).to eq 'shipped'
      expect(after[:locator]).to eq 'a1b2'
      expect(after[:bill_id]).to eq address.id
    end

    it 'updates an address without touching its other columns' do
      address = Factory[:address]
      AddressRepo.new(MAIN_CONTAINER).update(address.id, city: 'Boston')

      after = row(:addresses, address.id)
      expect(after[:city]).to eq 'Boston'
      expect(after[:state]).to eq address.state
      expect(after[:user_id]).to eq address.user_id
    end

    it 'stores a token digest without touching the token row otherwise' do
      access = Factory[:access_token]
      token = AccessTokenRepo.new(MAIN_CONTAINER).generate(access.id)

      after = row(:access_tokens, access.id)
      expect(BCrypt::Password.new(after[:token_digest])).to eq token
      expect(after[:user_id]).to eq access.user_id
      expect(after[:api_key_id]).to eq access.api_key_id
    end
  end
end
