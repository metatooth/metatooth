# frozen_string_literal: true

Factory.define(:plan) do |f|
  f.locator { Locator.generate }
  f.sequence(:name) { |n| "name #{n}" }
  f.timestamps
end
