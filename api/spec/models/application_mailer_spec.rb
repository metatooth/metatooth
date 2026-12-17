# frozen_string_literal: true

require_relative '../spec_helper'
require_relative '../../app/models/application_mailer'

RSpec.describe ApplicationMailer do
  describe '.transport' do
    around do |example|
      names = %w[SMTP_HOST SMTP_PORT SMTP_USER SMTP_PASSWORD]
      saved = ENV.to_h.slice(*names)
      names.each { |name| ENV.delete(name) }
      example.run
    ensure
      names.each { |name| ENV.delete(name) }
      ENV.update(saved)
    end

    it 'leaves delivery to Pony when SMTP_HOST is unset' do
      expect(described_class.transport).to eq({})
    end

    it 'uses SMTP on port 25 by default' do
      ENV['SMTP_HOST'] = 'mail.example'

      expect(described_class.transport)
        .to eq(via: :smtp, via_options: { address: 'mail.example', port: 25 })
    end

    it 'uses SMTP_PORT when set' do
      ENV['SMTP_HOST'] = 'mail.example'
      ENV['SMTP_PORT'] = '1025'

      expect(described_class.transport[:via_options][:port]).to eq(1025)
    end

    it 'logs in over STARTTLS when SMTP_USER is set' do
      ENV['SMTP_HOST'] = 'mail.example'
      ENV['SMTP_PORT'] = '587'
      ENV['SMTP_USER'] = 'sender'
      ENV['SMTP_PASSWORD'] = 'secret'

      expect(described_class.transport[:via_options])
        .to eq(address: 'mail.example', port: 587, user_name: 'sender',
               password: 'secret', authentication: :login,
               enable_starttls_auto: true)
    end
  end
end
