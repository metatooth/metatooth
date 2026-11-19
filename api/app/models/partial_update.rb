# frozen_string_literal: true

# Mixin for single-root ROM repositories that replaces the generated
# `update: :by_pk` command.
#
# That command runs the relation's input schema, which fills every attribute
# that has a `default { ... }` (locator, confirmation_token, type, created_at,
# deleted, ...) whenever it is missing from the update hash. A partial update
# such as `update(id, reset_password_sent_at: now)` therefore regenerated
# locators and tokens and reset an Admin's type to 'User'.
#
# This writes exactly the given columns and nothing else.
module PartialUpdate
  # @param id [Integer] primary key of the row
  # @param attrs [Hash] columns to change; unknown keys and the primary key
  #   are ignored
  # @return [ROM::Struct] the updated row
  def update(id, attrs)
    relation = public_send(self.class.root)
    changes = writable_changes(relation.schema, attrs)

    row = relation.by_pk(id)
    row.dataset.update(changes) unless changes.empty?
    row.one!
  end

  private

  # Known, non-key columns from +attrs+, plus a refreshed updated_at.
  def writable_changes(schema, attrs)
    columns = schema.map(&:name)
    changes = attrs.to_h.transform_keys(&:to_sym).slice(*columns)
                   .except(*schema.primary_key.map(&:name))
    changes[:updated_at] ||= DateTime.now if columns.include?(:updated_at)
    changes
  end
end
