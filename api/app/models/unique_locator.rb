# frozen_string_literal: true

# Retries an insert whose generated locator collided with an existing row.
#
# Each attempt runs in a savepoint so a unique violation does not abort an
# enclosing transaction. A caller-supplied locator is never retried.
module UniqueLocator
  MAX_ATTEMPTS = 3

  def retrying_locator_collisions(attrs)
    attempts = 0
    begin
      attempts += 1
      transaction(savepoint: true) { yield }
    rescue ROM::SQL::UniqueConstraintError => e
      raise unless retryable_collision?(attrs, e, attempts)

      retry
    end
  end

  private

  def retryable_collision?(attrs, error, attempts)
    attempts < MAX_ATTEMPTS &&
      !attrs.to_h.transform_keys(&:to_sym).key?(:locator) &&
      error.message.include?('locator')
  end
end
