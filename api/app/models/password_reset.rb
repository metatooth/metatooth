# frozen_string_literal: true

# Helper object for password reset
class PasswordReset
  # How long a reset link stays usable after it is issued.
  TOKEN_LIFETIME = 2 * 60 * 60

  attr_accessor :email, :reset_password_redirect_url, :password,
                :reset_token, :updating

  def create
    (!user.nil? &&
       valid? &&
       user_repo.init_password_reset(user[:id], reset_password_redirect_url))
  end

  def errors
    updating ? update_errors : create_errors
  end

  def initialize(params)
    return unless params

    self.email = params[:email]
    self.reset_password_redirect_url = params[:reset_password_redirect_url]
    self.reset_token = params[:reset_token]
    self.password = params[:password]
  end

  # @return [String, nil] the stored redirect URL with the token added, or
  #   nil if the stored URL is not (or is no longer) a trusted origin
  def redirect_url
    return nil unless TrustedRedirect.trusted?(user[:reset_password_redirect_url])

    build_redirect_url
  end

  def update
    self.updating = true
    (!user.nil? &&
     valid? &&
     user_repo.complete_password_reset(reset_token, password, TOKEN_LIFETIME))
  end

  def user
    @user ||= retrieve_user
  end

  def valid?
    if updating
      return false if blank?(password)
    else
      return false if blank?(email)
      return false if blank?(reset_password_redirect_url)
      return false unless TrustedRedirect.trusted?(reset_password_redirect_url)
    end

    true
  end

  private

  def update_errors
    blank?(password) ? ['password must be present'] : []
  end

  def create_errors
    errors = []
    errors.append('email must be present') if blank?(email)
    errors.concat(redirect_url_errors)
  end

  def redirect_url_errors
    return ['reset_password_redirect_url must be present'] if blank?(reset_password_redirect_url)
    return [] if TrustedRedirect.trusted?(reset_password_redirect_url)

    ['reset_password_redirect_url must be a trusted URL']
  end

  def blank?(str)
    str.nil? || str.empty?
  end

  def retrieve_user
    if updating || reset_token
      user_with_token
    else
      user_with_email
    end
  end

  def user_with_email
    user_repo.by_email(email.downcase)
  rescue StandardError
    nil
  end

  # A blank token must never be looked up (`WHERE token IS NULL` would match
  # every user without a pending reset) and an old token is treated as unknown.
  def user_with_token
    return nil if blank?(reset_token)

    found = user_repo.by_token(reset_token)
    found if token_fresh?(found)
  rescue StandardError
    nil
  end

  def token_fresh?(found)
    sent_at = found[:reset_password_sent_at]
    !sent_at.nil? && (Time.now - sent_at.to_time) <= TOKEN_LIFETIME
  end

  def user_repo
    @user_repo ||= UserRepo.new(MAIN_CONTAINER)
  end

  # Adds the token to the query string, keeping any existing parameters and
  # the fragment (so "https://app/reset#form" becomes
  # "https://app/reset?reset_token=...#form").
  def build_redirect_url
    uri = URI(user[:reset_password_redirect_url])
    query = URI.decode_www_form(uri.query.to_s)
    query << ['reset_token', reset_token]
    uri.query = URI.encode_www_form(query)
    uri.to_s
  end
end
