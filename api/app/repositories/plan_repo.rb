# frozen_string_literal: true

# Conviences for plans
class PlanRepo < ROM::Repository[:plans]
  include PartialUpdate
  include UniqueLocator

  def create(attrs)
    retrying_locator_collisions(attrs) { plans.command(:create).call(attrs) }
  end

  def by_id(id)
    plans.active.by_pk(id).one!
  end

  def by_locator(locator)
    plans.active.where(locator: locator).one!
  end

  def delete(id)
    update(id, deleted: true, deleted_at: DateTime.now)
  end

  def plan_with_revisions(locator)
    plans.active.where(locator: locator).combine(:revisions)
  end
end
