# frozen_string_literal: true

require_relative '../spec_helper'

# Behavior of the zip and state rules (the matcher specs only check that the
# macros are wired up).
RSpec.describe AddressContract do
  def errors_for(extra)
    base = { name: 'n', address1: '1 A St', city: 'B', state: 'MA',
             user_id: 1 }
    described_class.new.call(base.merge(extra)).errors(full: true).to_h
  end

  { zip5: 5, zip4: 4 }.each do |field, digits|
    describe field.to_s do
      let(:valid) { '1' * digits }
      let(:message) { ["#{field} must_be_a_valid_zip#{digits}_code"] }

      it 'accepts exactly the right number of digits' do
        expect(errors_for(field => valid)).to be_empty
      end

      it 'treats an absent, nil or blank value as not provided' do
        expect(errors_for({})).to be_empty
        expect(errors_for(field => nil)).to be_empty
        expect(errors_for(field => '')).to be_empty
      end

      it 'rejects too few digits' do
        expect(errors_for(field => '1' * (digits - 1)))
          .to eq(field => message)
      end

      it 'rejects too many digits' do
        expect(errors_for(field => '1' * (digits + 1)))
          .to eq(field => message)
      end

      it 'rejects non-digits of any length' do
        expect(errors_for(field => 'a' * digits)).to eq(field => message)
        expect(errors_for(field => 'abcdef')).to eq(field => message)
      end

      it 'rejects a valid value hidden behind a newline' do
        expect(errors_for(field => "#{valid}\nx")).to eq(field => message)
      end

      it 'rejects a number sent instead of a string' do
        expect(errors_for(field => ('1' * digits).to_i))
          .to eq(field => message)
      end
    end
  end

  it 'interpolates the length into the message (not a literal {num})' do
    expect(errors_for(zip5: '1234').values.flatten.join).to_not include('{num}')
  end

  describe 'state' do
    it 'accepts two capital letters' do
      expect(errors_for(state: 'NY')).to be_empty
    end

    it 'rejects anything else, including a value hidden behind a newline' do
      ['ny', 'N', 'NYC', "NY\nxx", '12'].each do |state|
        expect(errors_for(state: state))
          .to eq(state: ['state must_be_a_valid_state_code'])
      end
    end
  end
end
