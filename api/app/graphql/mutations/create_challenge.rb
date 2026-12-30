module Mutations
  class CreateChallenge < BaseMutation
    argument :slug, String, required: true
    argument :title, String, required: true
    argument :category, String, required: true
    argument :difficulty, String, required: true
    argument :points, Integer, required: true
    argument :description, String, required: true
    argument :flag, String, required: true
    argument :requires_isolated_runner, Boolean, required: false, default_value: false
    type Types::ChallengeType
    def resolve(**args)
      admin!(context)
      flag = args.delete(:flag).strip
      raise GraphQL::ExecutionError, 'Flag must contain at least 12 characters.' if flag.length < 12
      digest = OpenSSL::HMAC.hexdigest('SHA256', ENV.fetch('FLAG_HMAC_KEY'), flag)
      Challenge.create!(**args.merge(slug: args[:slug].parameterize, flag_hmac: digest))
    rescue ActiveRecord::RecordInvalid => e
      raise GraphQL::ExecutionError, e.record.errors.full_messages.to_sentence
    end
  end
end
