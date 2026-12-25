WebAuthn.configure do |config|
  config.rp_name = 'Noodles'

  allowed_origins =
    if ENV['WEBAUTHN_ALLOWED_ORIGINS'].present?
      ENV['WEBAUTHN_ALLOWED_ORIGINS'].split(',').map(&:strip).reject(&:blank?)
    elsif Rails.env.production?
      if ENV['RAILWAY_PUBLIC_DOMAIN'].present?
        ["https://#{ENV['RAILWAY_PUBLIC_DOMAIN']}"]
      else
        ['https://getnoodl.es']
      end
    elsif Rails.env.development?
      ["http://localhost:#{ENV.fetch('PORT', 3000)}", 'http://localhost:3000', 'http://localhost:5100'].uniq
    else
      ['http://localhost:3000']
    end

  config.allowed_origins = allowed_origins

  if ENV['WEBAUTHN_RP_ID'].present?
    config.rp_id = ENV['WEBAUTHN_RP_ID']
  elsif !Rails.env.production?
    config.rp_id = 'localhost'
  elsif allowed_origins.size > 1
    config.rp_id = URI.parse(allowed_origins.first).host
  end
end
