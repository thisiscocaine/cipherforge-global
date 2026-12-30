WebAuthn.configure do |config|
  config.origin = ENV.fetch('FRONTEND_ORIGIN', 'https://www.sagarpanthi.com.np')
  config.rp_id = ENV.fetch('WEBAUTHN_RP_ID', 'sagarpanthi.com.np')
  config.rp_name = 'CTF-arisksec'
  config.credential_options_timeout = 120_000
  config.algorithms = %w[ES256 RS256 EdDSA]
end
