# frozen_string_literal: true

require_relative '../spec_helper'

RSpec.describe OrderContract do
  def errors_for(extra)
    described_class.new.call({ user_id: 1 }.merge(extra))
                   .errors(full: true).to_h
  end

  described_class::TIMESTAMP_FIELDS.each do |field|
    describe field.to_s do
      let(:message) { { field => ["#{field} must_be_a_valid_date"] } }

      it 'accepts real dates in several formats' do
        ['1974-06-21 00:00:00 -0400', '2024-05-10T12:00:00Z',
         '2024-05-10'].each do |value|
          expect(errors_for(field => value)).to be_empty
        end
      end

      it 'accepts values already read from the database' do
        expect(errors_for(field => Time.now)).to be_empty
        expect(errors_for(field => DateTime.now)).to be_empty
        expect(errors_for(field => nil)).to be_empty
        expect(errors_for({})).to be_empty
      end

      it 'rejects strings that are not dates' do
        ['not-a-date', '2024-13-45', 'tomorrow-ish', ''].each do |value|
          expect(errors_for(field => value)).to eq(message)
        end
      end

      it 'rejects a non-date type' do
        expect(errors_for(field => 12_345)).to eq(message)
        expect(errors_for(field => [1])).to eq(message)
      end
    end
  end

  describe '.coerce_timestamps' do
    it 'converts submitted strings to the same instant in local time' do
      out = described_class.coerce_timestamps(
        user_id: 1, shipped_impression_kit_at: '1974-06-21 00:00:00 -0400'
      )
      expect(out[:shipped_impression_kit_at])
        .to eq Time.new(1974, 6, 21, 0, 0, 0, '-04:00')
      expect(out[:shipped_impression_kit_at].utc_offset)
        .to eq Time.at(out[:shipped_impression_kit_at]).utc_offset
    end

    it 'leaves other keys, nil values and existing Times alone' do
      now = Time.now
      out = described_class.coerce_timestamps(
        user_id: 1, shipped_impression_kit_at: nil,
        received_impression_kit_at: now
      )
      expect(out).to eq(user_id: 1, shipped_impression_kit_at: nil,
                        received_impression_kit_at: now)
    end
  end
end
