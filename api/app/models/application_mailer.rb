# frozen_string_literal: true

require 'erb'
require 'pony'

# A base class for e-mailing.
#
# Every delivery uses its own instance, so the values a template renders
# (+@user+, +@product+, ...) are never shared between concurrent requests.
class ApplicationMailer
  DEFAULT_FROM = 'noreply@metatooth.com'
  DEFAULT_DOMAIN = 'https://api.metatooth.com'
  VIEWS = File.expand_path('../views/mailers', __dir__)

  # Sender address for outgoing mail (override with MAIL_FROM).
  def self.from
    ENV.fetch('MAIL_FROM', DEFAULT_FROM)
  end

  # Canonical public origin used to build absolute links in e-mails
  # (override with PUBLIC_API_URL).
  def self.domain
    ENV.fetch('PUBLIC_API_URL', DEFAULT_DOMAIN).chomp('/')
  end

  # Delivery settings: SMTP to SMTP_HOST (port SMTP_PORT, default 25) when it is
  # set, otherwise Pony's own default. Setting SMTP_USER (with SMTP_PASSWORD)
  # logs in to the server, and only over STARTTLS.
  def self.transport
    host = ENV.fetch('SMTP_HOST', '')
    return {} if host.empty?

    options = { address: host, port: Integer(ENV.fetch('SMTP_PORT', 25)) }
    { via: :smtp, via_options: options.merge(credentials) }
  end

  def self.credentials
    user = ENV.fetch('SMTP_USER', '')
    return {} if user.empty?

    { user_name: user, password: ENV.fetch('SMTP_PASSWORD'),
      authentication: :login, enable_starttls: true }
  end
  private_class_method :credentials

  # @param assigns [Hash] values exposed to the template as instance variables
  def initialize(**assigns)
    @domain = self.class.domain
    assigns.each { |name, value| instance_variable_set("@#{name}", value) }
  end

  def deliver(to:, subject:, template:)
    body = ERB.new(File.read("#{VIEWS}/#{template}.text.erb")).result(binding)
    Pony.mail(to:, from: self.class.from, subject:, body:, **self.class.transport)
  end
end
