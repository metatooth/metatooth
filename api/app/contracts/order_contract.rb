# frozen_string_literal: true

# Validation of an order
class OrderContract < Dry::Validation::Contract
  TIMESTAMP_FIELDS = %i[shipped_impression_kit_at
                        received_impression_kit_at
                        shipped_custom_night_guard_at].freeze

  # Parses a submitted timestamp, or returns nil if it is not a real date.
  # Existing values read back from the database are already Time objects.
  def self.parse_timestamp(value)
    case value
    when nil, Time, DateTime then value
    when String then value.strip.empty? ? nil : DateTime.parse(value)
    end
  rescue Date::Error
    nil
  end

  # The timestamp columns carry no zone and PostgreSQL discards the offset of
  # a literal, so write the instant as local wall-clock time. Reading it back
  # (as local time) then yields the same instant whatever the server zone.
  def self.coerce_timestamps(attrs)
    attrs.merge(attrs.slice(*TIMESTAMP_FIELDS).transform_values do |value|
      value.is_a?(String) ? parse_timestamp(value).to_time.localtime : value
    end)
  end

  register_macro(:timestamp) do
    next if value.nil?

    key.failure('must_be_a_valid_date') if OrderContract.parse_timestamp(value).nil?
  end

  params do
    required(:user_id).filled(:int?)
    TIMESTAMP_FIELDS.each { |field| optional(field) }
  end

  TIMESTAMP_FIELDS.each { |field| rule(field).validate(:timestamp) }
end
