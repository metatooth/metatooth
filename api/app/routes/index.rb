# frozen_string_literal: true

require 'sinatra'

require_relative '../version'
require_relative 'authentication'

# The application.
class App
  include Authentication

  register do
    def auth(_type)
      condition do
        halt 401 unless send(type?.to_s)
      end
    end
  end

  helpers do
    def admin?
      user? && @user.admin?
    end

    def user?
      @user != nil
    end

    def user_manager?
      user? && @user.user_manager?
    end
  end

  before do
    # Set first so error responses (401, 406) and the public routes that skip
    # authentication below are readable by browser clients too.
    response['Access-Control-Allow-Origin'] = '*'

    acceptable?

    # Bodies are JSON unless a route says otherwise (see the text routes).
    content_type :json

    target = request.path_info.split('/')[1]
    pass if target.nil?
    pass if %w[commit password_resets user_confirmations version].include?(target)
    pass if request.env['REQUEST_METHOD'] == 'OPTIONS'

    @user = nil

    validate_auth_scheme
    authenticate_client
  end

  # Decode JSON request bodies into params so every route reads
  # params[:data] the same way (form-encoded bodies already arrive there).
  # Runs after authentication so unauthenticated callers get a 401 first.
  before do
    decode_json_body
  end

  def acceptable?
    unacceptable! unless accepted_media_type
  end

  # A lookup that found nothing is a 404. Any other tuple-count mismatch
  # (for example duplicate locators) is a data problem, not a client error.
  error ROM::TupleCountMismatchError do
    e = env['sinatra.error']
    resource_not_found if e.message.include?('does not contain any tuples')

    server_error!(e)
  end

  error Sinatra::NotFound do
    resource_not_found
  end

  error StandardError do
    e = env['sinatra.error']
    status_code = e.respond_to?(:http_status) ? e.http_status : 500
    halt(status_code) if status_code < 500

    cause = e.respond_to?(:wrapped_exception) ? e.wrapped_exception : nil
    case cause
    when PG::InvalidTextRepresentation, PG::NumericValueOutOfRange
      # e.g. GET /users/abc: the id cannot name a record.
      resource_not_found
    when PG::DatetimeFieldOverflow, PG::InvalidDatetimeFormat
      unprocessable_entity!(['a date/time value is invalid'])
    else
      server_error!(e)
    end
  end

  get '/' do
    content_type :text
    'OK'
  end

  get '/version' do
    { version: Version.string }.to_json
  end

  protected

  def metaspace_json_v1(data, _options)
    data.to_json
  end

  def accepted_media_type
    @accepted_media_type ||= find_acceptable
  end

  def accepted_media_types
    @accepted_media_types ||= {
      '*/*' => :metaspace_json_v1,
      'application/*' => :metaspace_json_v1,
      'application/json' => :metaspace_json_v1,
      'application/vnd.metaspace.v1+json' => :metaspace_json_v1
    }
  end

  def find_acceptable
    accept_header = request.env['HTTP_ACCEPT']
    accept = Rack::Accept::MediaType.new(accept_header).qvalues

    accept.each do |media_type, _q|
      return media_type if accepted_media_types[media_type]
    end

    nil
  end

  JSON_MEDIA_TYPE = %r{\Aapplication/(?:[\w.+-]+\+)?json\z}i

  def decode_json_body
    return unless request.media_type.to_s.match?(JSON_MEDIA_TYPE)

    raw = request.body.read.to_s
    request.body.rewind
    return if raw.strip.empty?

    params.merge!(json_object(raw))
  end

  # Parses +raw+ and enforces the body shape: an object whose optional `data`
  # member is also an object.
  def json_object(raw)
    body = JSON.parse(raw)
    bad_request!('Request body must be a JSON object.') unless body.is_a?(Hash)
    bad_request!("'data' must be a JSON object.") if body.key?('data') && !body['data'].is_a?(Hash)

    body
  rescue JSON::ParserError
    bad_request!('Request body is not valid JSON.')
  end

  # Parses a date/time query parameter, or returns +default+ when absent.
  def time_param(name, default)
    value = params[name].to_s
    return default if value.empty?

    Time.parse(value)
  rescue ArgumentError
    bad_request!("#{name} must be a valid date/time.")
  end

  def resource_not_found
    halt(404)
  end

  def bad_request!(message)
    halt(400, { error: { message: } }.to_json)
  end

  # Unexpected failure: log it, but do not leak internals to the client.
  def server_error!(error)
    warn "Application error\n#{error.class}: #{error.message}\n" \
         "#{error.backtrace&.join("\n")}"
    halt(500, { error: { message: 'Internal server error.' } }.to_json)
  end

  def unacceptable!
    accept = request.env['HTTP_ACCEPT']
    halt(406, {
      error: {
        message: "No acceptable media type in Accept header: #{accept}",
        acceptable_media_types: @accepted_media_types.keys
      }
    }.to_json)
  end

  def unprocessable_entity!(errors)
    halt(422, {
      error: {
        message: "Invalid parameters for resource #{errors.class}.",
        invalid_params: errors
      }
    }.to_json)
  end
end
