# frozen_string_literal: true

require_relative '../spec_helper'

RSpec.describe RevisionRepo do
  let(:repo) { RevisionRepo.new(MAIN_CONTAINER) }
  let(:plan) { Factory[:plan] }
  let(:revisions) { MAIN_CONTAINER.relations[:revisions] }

  def attrs
    { location: 'example.org' }
  end

  it 'numbers revisions from zero in order' do
    3.times { repo.create_next(plan.id, attrs) }
    expect(revisions.where(plan_id: plan.id).order(:number).map { |r| r[:number] })
      .to eq [0, 1, 2]
  end

  it 'never reuses the number of a deleted revision' do
    first = repo.create_next(plan.id, attrs)
    repo.delete(first[:id])
    second = repo.create_next(plan.id, attrs)
    expect(second[:number]).to eq 1
  end

  it 'numbers each plan independently' do
    other = Factory[:plan]
    repo.create_next(plan.id, attrs)
    expect(repo.create_next(other.id, attrs)[:number]).to eq 0
  end

  it 'assigns distinct numbers to concurrent requests' do
    plan
    errors = Queue.new
    threads = Array.new(8) do
      Thread.new do
        repo.create_next(plan.id, attrs)
      rescue StandardError => e
        errors << e
      end
    end
    threads.each(&:join)

    expect(errors.size).to eq 0
    numbers = revisions.where(plan_id: plan.id).map { |r| r[:number] }
    expect(numbers.sort).to eq (0..7).to_a
  end

  it 'enforces (plan_id, number) uniqueness at the database' do
    repo.create_next(plan.id, attrs)
    expect do
      repo.create(attrs.merge(plan_id: plan.id, number: 0))
    end.to raise_error(ROM::SQL::UniqueConstraintError)
  end
end
