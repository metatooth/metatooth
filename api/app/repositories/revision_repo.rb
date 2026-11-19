# frozen_string_literal: true

# Conveniences for a revision
class RevisionRepo < ROM::Repository[:revisions]
  include PartialUpdate
  include UniqueLocator

  def create(attrs)
    retrying_locator_collisions(attrs) { revisions.command(:create).call(attrs) }
  end

  # Creates a plan's next revision. The plan row is locked first so two
  # concurrent requests cannot read the same count and assign the same number
  # (revisions_plan_id_number_key backs this up).
  def create_next(plan_id, attrs)
    transaction do
      plans.by_pk(plan_id).dataset.for_update.all
      create(attrs.to_h.transform_keys(&:to_sym)
                  .merge(plan_id: plan_id, number: next_number(plan_id)))
    end
  end

  def by_id(id)
    revisions.active.by_pk(id).one!
  end

  def by_locator(locator)
    revisions.active.where(locator: locator).one!
  end

  def by_plan_and_locator(plan_id, locator)
    revisions.active.where(plan_id: plan_id, locator: locator).one!
  end

  # Counts soft-deleted rows too so numbers are never reused.
  def next_number(plan_id)
    revisions.where(plan_id: plan_id).count
  end

  def delete(id)
    update(id, deleted: true, deleted_at: DateTime.now)
  end
end
