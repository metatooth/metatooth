# frozen_string_literal: true

# Conveniences for the order repository.
class OrderRepo < ROM::Repository[:orders]
  include PartialUpdate

  commands :create

  def by_id(id)
    orders.active.by_pk(id).one!
  end

  def delete(id)
    update(id, deleted: true, deleted_at: DateTime.now)
  end

  def for_user(uid)
    orders.active.combine(:users).where(id: uid)
  end

  def query(conditions)
    orders.active.where(conditions).to_a
  end
end
