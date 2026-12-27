# frozen_string_literal: true

require_relative '../models/user_mailer'
require_relative '../models/password_reset'

# Controller for password resets
class App
  options '/password_resets' do
    response['Access-Control-Allow-Origin'] = '*'
    response['Access-Control-Allow-Headers'] = 'Content-Type'
    response['Access-Control-Allow-Methods'] = 'POST'
  end

  options '/password_resets/:token' do
    response['Access-Control-Allow-Origin'] = '*'
    response['Access-Control-Allow-Headers'] = 'Content-Type'
    response['Access-Control-Allow-Methods'] = 'GET, PUT'
  end

  get '/password_resets/:token' do
    reset = PasswordReset.new(reset_token: params[:token])
    resource_not_found unless reset.user
    url = reset.redirect_url
    resource_not_found unless url
    redirect(url, 303)
  end

  post '/password_resets' do
    resource_not_found unless reset.user

    if reset.create
      UserMailer.reset_password(reset.user.attributes)
      halt(204)
    else
      unprocessable_entity!(reset.errors)
    end
  end

  put '/password_resets/:token' do
    reset.reset_token = params[:token]
    resource_not_found unless reset.user

    if reset.update
      halt(204)
    elsif reset.errors.empty?
      # Valid input, but the token was consumed or superseded meanwhile.
      resource_not_found
    else
      unprocessable_entity!(reset.errors)
    end
  end

  private

  def reset
    @reset ||= PasswordReset.new(reset_params)
  end

  def reset_params
    params[:data]&.slice(:email, :reset_password_redirect_url, :password)
  end
end
