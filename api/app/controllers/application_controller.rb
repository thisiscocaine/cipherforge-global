class ApplicationController < ActionController::API
  class Unauthorized < StandardError; end
  SESSION_COOKIE = '__Host-ctfarisksec'
  before_action :set_security_headers

  private

  def set_security_headers
    response.headers['Cache-Control'] = 'no-store'
    response.headers['Pragma'] = 'no-cache'
    response.headers['X-Content-Type-Options'] = 'nosniff'
    response.headers['X-Frame-Options'] = 'DENY'
    response.headers['Referrer-Policy'] = 'no-referrer'
    response.headers['Cross-Origin-Resource-Policy'] = 'same-site'
  end

  def require_exact_origin!
    expected = ENV.fetch('FRONTEND_ORIGIN', 'https://www.sagarpanthi.com.np')
    origin = request.headers['Origin']
    raise ActionController::BadRequest, 'Origin validation failed' unless origin == expected
  end

  def current_web_session
    raw = cookies_from_header[SESSION_COOKIE]
    return nil if raw.blank?
    WebSession.active.includes(:user).find_by(token_digest: Digest::SHA256.hexdigest(raw))
  end

  def current_user
    @current_user ||= current_web_session&.user
  end

  def cookies_from_header
    @cookies_from_header ||= request.headers['Cookie'].to_s.split(';').filter_map do |part|
      key, value = part.strip.split('=', 2)
      [key, value] if key && value
    end.to_h
  end

  def require_session!
    raise Unauthorized, 'Sign in required' unless current_user
  end


  def issue_session!(user)
    raw = SecureRandom.urlsafe_base64(48)
    csrf = SecureRandom.urlsafe_base64(32)
    WebSession.create!(user: user, token_digest: Digest::SHA256.hexdigest(raw), csrf_token: csrf,
      expires_at: 2.hours.from_now, last_seen_at: Time.current,
      user_agent_digest: Digest::SHA256.hexdigest(request.user_agent.to_s)[0,32])
    response.set_header('Set-Cookie', "#{SESSION_COOKIE}=#{raw}; Path=/; Secure; HttpOnly; SameSite=Strict; Max-Age=7200")
    { user: user.public_json, csrfToken: csrf }
  end

  def require_csrf!
    require_exact_origin!
    session = current_web_session
    supplied = request.headers['X-CSRF-Token'].to_s
    raise ActionController::InvalidAuthenticityToken, 'CSRF validation failed' unless session && supplied.present? && ActiveSupport::SecurityUtils.secure_compare(session.csrf_token, supplied)
  end
end
