class PasskeysController < ApplicationController
  def registration_options
    require_csrf!
    require_session!
    user = current_user
    AbuseLimiter.enforce!(user: user, bucket: 'webauthn:register', limit: 5, window: 3600)
    user.update!(webauthn_user_handle: WebAuthn.generate_user_handle) if user.webauthn_user_handle.blank?
    options = WebAuthn::Credential.options_for_create(
      user: { id: user.webauthn_user_handle, name: user.email, display_name: user.handle },
      exclude: user.passkeys.pluck(:external_id),
      authenticator_selection: { resident_key: 'required', user_verification: 'required' },
      attestation: 'none'
    )
    challenge = WebauthnChallenge.create!(challenge_id: SecureRandom.uuid, user: user, purpose: 'registration', challenge: options.challenge, expires_at: 3.minutes.from_now)
    render json: { challengeId: challenge.challenge_id, options: options.as_json }
  rescue ChallengeEngine::Rejected
    render json: { error: 'Passkey enrollment is temporarily rate-limited.' }, status: :too_many_requests
  end

  def registration_verify
    require_csrf!
    require_session!
    challenge = WebauthnChallenge.unconsumed.find_by!(challenge_id: params[:challengeId], user: current_user, purpose: 'registration')
    AbuseLimiter.enforce!(user: current_user, bucket: 'webauthn:register:verify', limit: 5, window: 3600)
    credential = WebAuthn::Credential.from_create(params.require(:credential).to_unsafe_h)
    credential.verify(challenge.challenge)
    transports = params[:credential][:response][:transports] rescue []
    ActiveRecord::Base.transaction do
      challenge.lock!
      raise WebAuthn::Error, 'Registration challenge already used' if challenge.used_at.present?
      Passkey.create!(user: current_user, external_id: credential.id, public_key: credential.public_key,
        sign_count: credential.sign_count, transports: transports, label: params[:label].to_s.strip.first(48).presence || 'My passkey')
      challenge.update!(used_at: Time.current)
    end
    render json: { ok: true }
  rescue WebAuthn::Error, ActiveRecord::RecordNotFound, ActionController::ParameterMissing
    render json: { error: 'Passkey registration could not be verified.' }, status: :unprocessable_entity
  end

  def authentication_options
    require_exact_origin!
    AbuseLimiter.enforce!(user: nil, ip: request.remote_ip, bucket: 'webauthn:login:ip', limit: 30, window: 600)
    # Discoverable credentials keep the response independent of account existence.
    # No email lookup or allow-list is returned, preventing passkey-account enumeration.
    options = WebAuthn::Credential.options_for_get(allow: [], user_verification: 'required')
    challenge = WebauthnChallenge.create!(challenge_id: SecureRandom.uuid, user: nil, purpose: 'authentication', challenge: options.challenge, expires_at: 3.minutes.from_now)
    render json: { challengeId: challenge.challenge_id, options: options.as_json }
  rescue ChallengeEngine::Rejected
    render json: { error: 'Passkey sign-in is temporarily rate-limited.' }, status: :too_many_requests
  end

  def authentication_verify
    require_exact_origin!
    AbuseLimiter.enforce!(user: nil, ip: request.remote_ip, bucket: 'webauthn:verify:ip', limit: 30, window: 600)
    challenge = WebauthnChallenge.unconsumed.find_by!(challenge_id: params[:challengeId], purpose: 'authentication')
    credential = WebAuthn::Credential.from_get(params.require(:credential).to_unsafe_h)
    stored = Passkey.find_by!(external_id: credential.id)
    user = stored.user
    AbuseLimiter.enforce!(user: user, bucket: 'webauthn:verify:user', limit: 8, window: 600)
    credential.verify(challenge.challenge, public_key: stored.public_key, sign_count: stored.sign_count)
    ActiveRecord::Base.transaction do
      challenge.lock!
      raise WebAuthn::Error, 'Challenge already consumed' if challenge.used_at.present?
      challenge.update!(used_at: Time.current)
      stored.lock!
      stored.update!(sign_count: credential.sign_count, last_used_at: Time.current)
    end
    render json: issue_session!(user)
  rescue WebAuthn::Error, ActiveRecord::RecordNotFound, ActionController::ParameterMissing, ChallengeEngine::Rejected
    render json: { error: 'Passkey authentication failed. Try again or use your password and authenticator code.' }, status: :unauthorized
  end

  def destroy
    require_csrf!
    require_session!
    passkey = current_user.passkeys.find_by!(external_id: params[:credential_id])
    raise ActionController::BadRequest, 'At least one recovery-capable sign-in method must remain.' if current_user.passkeys.count == 1 && current_user.role == 'admin'
    passkey.destroy!
    head :no_content
  end
end
