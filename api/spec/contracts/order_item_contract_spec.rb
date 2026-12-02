# frozen_string_literal: true

require_relative '../spec_helper'

# Specification for the OrderItemContract.
describe OrderItemContract do
  subject(:errors) { described_class.new.call(input).errors.to_h }

  context 'with an integer quantity' do
    let(:input) { { quantity: 2 } }

    it { is_expected.to be_empty }
  end

  context 'without a quantity' do
    let(:input) { {} }

    it { is_expected.to eq(quantity: ['is missing']) }
  end

  context 'with a blank quantity' do
    let(:input) { { quantity: '' } }

    it { is_expected.to eq(quantity: ['must be filled']) }
  end

  context 'with a quantity that is not an integer' do
    let(:input) { { quantity: 'many' } }

    it { is_expected.to eq(quantity: ['must be an integer']) }
  end
end
