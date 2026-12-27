# frozen_string_literal: true

require_relative '../spec_helper'

RSpec.describe Locator do
  it 'generates 16 hex characters (64 bits), not 4' do
    expect(Locator.generate).to match(/\A\h{16}\z/)
  end

  it 'does not repeat across many draws' do
    draws = Array.new(20_000) { Locator.generate }
    expect(draws.uniq.size).to eq draws.size
  end
end

RSpec.describe 'locator uniqueness' do
  repos = {
    plan: [PlanRepo, :plan, { name: 'p' }],
    asset: [AssetRepo, :asset, { url: 'https://x.test/a' }],
    revision: [RevisionRepo, :revision, { location: 'x.org', number: 0 }]
  }

  repos.each do |name, (repo_class, factory, attrs)|
    describe "#{name}s" do
      let(:repo) { repo_class.new(MAIN_CONTAINER) }
      let(:existing) { Factory[factory] }

      def new_attrs(base, name, existing)
        return base unless name == :revision

        base.merge(plan_id: existing.plan_id, number: 99)
      end

      it 'rejects a duplicate locator at the database' do
        expect do
          repo.create(new_attrs(attrs, name, existing)
                      .merge(locator: existing.locator))
        end.to raise_error(ROM::SQL::UniqueConstraintError)
      end

      it 'retries with a fresh locator when a generated one collides' do
        allow(Locator).to receive(:generate)
          .and_return(existing.locator, 'f' * 16)

        created = repo.create(new_attrs(attrs, name, existing))
        expect(created[:locator]).to eq('f' * 16)
      end

      it 'gives up after repeated collisions' do
        allow(Locator).to receive(:generate).and_return(existing.locator)

        expect { repo.create(new_attrs(attrs, name, existing)) }
          .to raise_error(ROM::SQL::UniqueConstraintError)
        expect(Locator).to have_received(:generate)
          .exactly(UniqueLocator::MAX_ATTEMPTS).times
      end
    end
  end
end
