class SessionsController < ApplicationController
  def create
    require_exact_origin!
    tokens = params.permit(:accessToken, :idToken)
    identity = CognitoTokenVerifier.new.verify!(tokens[:accessToken], tokens[:idToken])
    raise ApplicationController::Unauthorized, 'Verified email is required' unless identity.fetch(:email_verified, false)
    user = User.find_or_initialize_by(cognito_sub: identity.fetch(:sub))
    user.email = identity.fetch(:email)
    user.handle = identity.fetch(:handle).presence || identity.fetch(:email).split('@').first.gsub(/[^A-Za-z0-9_-]/, '_')[0,24]
    user.role = identity.fetch(:groups, []).include?('platform-admins') ? 'admin' : 'competitor'
    user.save!
    render json: issue_session!(user)
  rescue JWT::DecodeError, KeyError, ActiveRecord::RecordInvalid, ApplicationController::Unauthorized => _e
    render json: { error: 'Authentication could not be verified.' }, status: :unauthorized
  end

  def show
    session = current_web_session
    return render json: { user: nil }, status: :unauthorized unless session && session.expires_at.future?
    session.update_column(:last_seen_at, Time.current)
    render json: { user: session.user.public_json, csrfToken: session.csrf_token }
  end

  def destroy
    require_csrf!
    session = current_web_session
    session&.update!(revoked_at: Time.current)
    response.set_header('Set-Cookie', "#{SESSION_COOKIE}=; Path=/; Secure; HttpOnly; SameSite=Strict; Max-Age=0")
    head :no_content
  end
end
