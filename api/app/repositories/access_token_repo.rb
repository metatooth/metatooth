# frozen_string_literal: true

# Conveniences for access tokens
class AccessTokenRepo < ROM::Repository[:access_tokens]
  include PartialUpdate

  commands :create

  def active_access_tokens_with_user
    access_tokens.where(deleted: false).combine(:user)
  end

  def by_id(id)
    access_tokens.active.by_pk(id).one!
  end

  def delete(id)
    update(id, deleted: true, deleted_at: DateTime.now)
  end

  # Revokes any active token for the user/API-key pair and issues a new one,
  # atomically. The user row is locked so concurrent logins queue up instead
  # of each seeing no previous token; the partial unique index backs this up.
  # @return [Array(ROM::Struct, String)] the new access token and its secret
  def replace(user_id:, api_key_id:)
    transaction do
      access_tokens.dataset.db[:users].where(id: user_id).for_update.first
      query(user_id:, api_key_id:).each { |previous| delete(previous[:id]) }

      access_token = create(user_id:, api_key_id:)
      [access_token, generate(access_token[:id])]
    end
  end

  def generate(id)
    token = SecureRandom.hex
    update(id, token_digest: BCrypt::Password.create(token))
    token
  end

  def query(conditions)
    access_tokens
      .map_to(AccessToken)
      .where(deleted: false)
      .where(conditions)
      .to_a
  end
end
