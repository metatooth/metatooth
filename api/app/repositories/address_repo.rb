# frozen_string_literal: true

# Conveniences for the address repository
class AddressRepo < ROM::Repository[:addresses]
  include PartialUpdate

  commands :create

  def by_id(id)
    addresses.active.by_pk(id).one!
  end

  def delete(id)
    update(id, deleted: true, deleted_at: DateTime.now)
  end
end
