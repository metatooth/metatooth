# frozen_string_literal: true

require 'uri'

# Allowlist of origins the API may send secrets to (e.g. password-reset
# tokens). Configured with TRUSTED_REDIRECT_ORIGINS, a comma-separated list
# such as "https://app.metatooth.com,http://localhost:3000". An unset or empty
# list trusts nothing.
module TrustedRedirect
  # @param url [String] absolute http(s) URL
  # @return [Boolean] whether the URL's scheme, host and port are allowlisted
  def self.trusted?(url)
    uri = URI.parse(url.to_s)
    return false unless %w[http https].include?(uri.scheme) && uri.host

    origins.include?(origin(uri))
  rescue URI::InvalidURIError
    false
  end

  def self.origins
    ENV.fetch('TRUSTED_REDIRECT_ORIGINS', '').split(',')
       .map { |o| o.strip.chomp('/') }.reject(&:empty?)
       .filter_map { |o| origin(URI.parse(o)) if o.match?(%r{\Ahttps?://}) }
  rescue URI::InvalidURIError
    []
  end

  def self.origin(uri)
    "#{uri.scheme}://#{uri.host.downcase}:#{uri.port}"
  end
end
