class ChallengeEngine
  class Rejected < StandardError; end
  MAX_ATTEMPTS_PER_MINUTE = 12

  def initialize(user:, event_slug:, challenge_id:, submitted_flag:)
    @user, @event_slug, @challenge_id, @submitted_flag = user, event_slug, challenge_id, submitted_flag.to_s
  end

  def call
    raise Rejected, 'Flag format is invalid.' unless @submitted_flag.bytesize.between?(8, 256) && @submitted_flag.valid_encoding?
    challenge = Challenge.find_by(id: @challenge_id, active: true)
    raise Rejected, 'Challenge is not available.' unless challenge
    event_challenge = EventChallenge.joins(:event).find_by(challenge_id: challenge.id, ctf_events: { status: 'live', slug: @event_slug })
    raise Rejected, 'Challenge is not attached to a live event.' unless event_challenge
    registration = EventRegistration.find_by(user_id: @user.id, event_id: event_challenge.event_id)
    raise Rejected, 'Register for this event before submitting flags.' unless registration

    AbuseLimiter.enforce!(user: @user, bucket: "flag:#{challenge.id}", limit: MAX_ATTEMPTS_PER_MINUTE, window: 60)
    existing = Solve.find_by(user_id: @user.id, challenge_id: challenge.id, event_id: event_challenge.event_id)
    return result(correct: true, already_solved: true, points: 0, message: 'This challenge is already solved.') if existing

    Submission.create!(user: @user, challenge: challenge, event: event_challenge.event, accepted: false)
    expected = challenge.flag_hmac.to_s
    candidate = OpenSSL::HMAC.hexdigest('SHA256', ENV.fetch('FLAG_HMAC_KEY'), @submitted_flag.strip)
    raise Rejected, 'Challenge flag is not configured yet.' if expected.blank?
    unless ActiveSupport::SecurityUtils.secure_compare(expected, candidate)
      return result(correct: false, already_solved: false, points: 0, message: 'Incorrect flag. Review the evidence and try again.')
    end

    Certificate.transaction do
      submission = Submission.where(user: @user, challenge: challenge, event: event_challenge.event).order(created_at: :desc).first
      submission&.update!(accepted: true)
      Solve.create!(user: @user, challenge: challenge, event: event_challenge.event, points_awarded: event_challenge.points_override || challenge.points)
    end
    cert = CertificateIssuer.new(user: @user, event: event_challenge.event).issue_if_complete!
    result(correct: true, already_solved: false, points: event_challenge.points_override || challenge.points,
      event_completed: cert.present?, certificate_id: cert&.uuid, message: cert ? 'Correct flag. Event completed — certificate issued.' : 'Correct flag. Points awarded.')
  rescue ActiveRecord::RecordNotUnique
    result(correct: true, already_solved: true, points: 0, message: 'This challenge is already solved.')
  end

  private
  def result(correct:, already_solved:, points:, message:, event_completed: false, certificate_id: nil)
    { correct: correct, already_solved: already_solved, points: points, event_completed: event_completed, certificate_id: certificate_id, message: message }
  end
end
