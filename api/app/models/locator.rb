# frozen_string_literal: true

require 'securerandom'

# Public, URL-safe identifiers for plans, revisions and assets.
#
# 2 random bytes (the previous size) give only 65,536 values, so about 300
# records already have a 50% chance of a collision. 8 bytes make collisions
# negligible; the database still enforces uniqueness (see db/setup.sql).
module Locator
  BYTES = 8

  def self.generate
    SecureRandom.hex(BYTES)
  end
end
