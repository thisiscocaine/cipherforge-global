module Mutations
  class SetChallengeFlag < BaseMutation
    argument :challenge_slug, String, required: true
    argument :flag, String, required: true
    type Types::ChallengeType
    def resolve(challenge_slug:, flag:)
      admin!(context)
      normalized = flag.to_s.strip
      raise GraphQL::ExecutionError, 'Flag must be 12–256 characters.' unless normalized.length.between?(12,256)
      challenge = Challenge.find_by!(slug: challenge_slug)
      challenge.update!(flag_hmac: OpenSSL::HMAC.hexdigest('SHA256', ENV.fetch('FLAG_HMAC_KEY'), normalized))
      challenge
    end
  end
end
