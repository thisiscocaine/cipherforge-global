require 'net/http'
require 'json'
require 'uri'

class CognitoTokenVerifier
  def verify!(access_token, id_token)
    raise JWT::DecodeError, 'Missing tokens' if access_token.blank? || id_token.blank?
    region = ENV.fetch('AWS_REGION', 'us-west-2')
    pool_id = ENV.fetch('COGNITO_USER_POOL_ID')
    client_id = ENV.fetch('COGNITO_CLIENT_ID')
    issuer = "https://cognito-idp.#{region}.amazonaws.com/#{pool_id}"
    keys = jwks_for("#{issuer}/.well-known/jwks.json")
    access = decode(access_token, keys, issuer, nil)
    id = decode(id_token, keys, issuer, client_id)
    raise JWT::DecodeError, 'Invalid access token use' unless access['token_use'] == 'access'
    raise JWT::DecodeError, 'Invalid access token client' unless ActiveSupport::SecurityUtils.secure_compare(access.fetch('client_id', ''), client_id)
    raise JWT::DecodeError, 'Invalid ID token use' unless id['token_use'] == 'id'
    raise JWT::DecodeError, 'Subject mismatch' unless access['sub'] == id['sub']
    raise JWT::DecodeError, 'Email is not verified' unless id['email_verified'] == true
    {
      sub: id.fetch('sub'), email: id.fetch('email'), email_verified: true,
      handle: id['custom:handle'], groups: id['cognito:groups'] || []
    }
  end

  private

  def decode(token, keys, issuer, audience)
    options = { algorithms: ['RS256'], jwks: keys, verify_iss: true, iss: issuer, verify_expiration: true }
    if audience
      options[:verify_aud] = true
      options[:aud] = audience
    else
      options[:verify_aud] = false
    end
    JWT.decode(token, nil, true, options).first
  end

  def jwks_for(url)
    Rails.cache.fetch("cognito-jwks:#{url}", expires_in: 6.hours) do
      uri = URI(url)
      response = Net::HTTP.start(uri.host, uri.port, use_ssl: true, open_timeout: 3, read_timeout: 3) { |http| http.get(uri.request_uri) }
      raise JWT::DecodeError, 'Identity provider key service unavailable' unless response.is_a?(Net::HTTPSuccess)
      JSON.parse(response.body)
    end.then { |body| JWT::JWK::Set.new(body) }
  end
end
