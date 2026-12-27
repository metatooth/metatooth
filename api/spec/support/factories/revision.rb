# frozen_string_literal: true

Factory.define(:revision) do |f|
  f.locator { Locator.generate }
  f.sequence(:number) { |n| n }
  f.location { 'example.org' }
  f.timestamps
  f.association(:plan)
end
