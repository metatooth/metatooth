# frozen_string_literal: true

# Conveniences for the product repository.
class ProductRepo < ROM::Repository[:products]
  include PartialUpdate

  commands :create

  def by_id(id)
    products.active.by_pk(id).one!
  end

  def delete(id)
    update(id, deleted: true, deleted_at: DateTime.now)
  end

  def query(conditions)
    products.active.where(conditions).to_a
  end
end
