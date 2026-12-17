# frozen_string_literal: true

require_relative '../spec_helper'
require_relative '../../app/models/application_mailer'

RSpec.describe ApplicationMailer do
  describe '.transport' do
    around do |example|
      saved = ENV.to_h.slice('SMTP_HOST', 'SMTP_PORT')
      ENV.delete('SMTP_HOST')
      ENV.delete('SMTP_PORT')
      example.run
    ensure
      ENV.delete('SMTP_HOST')
      ENV.delete('SMTP_PORT')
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
  end
end
