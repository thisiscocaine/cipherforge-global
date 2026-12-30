module Mutations
  class AttachChallenge < BaseMutation
    argument :event_slug, String, required: true
    argument :challenge_slug, String, required: true
    argument :required, Boolean, required: false, default_value: true
    type Types::EventType
    def resolve(event_slug:, challenge_slug:, required:)
      admin!(context)
      event = CtfEvent.find_by!(slug: event_slug)
      challenge = Challenge.find_by!(slug: challenge_slug)
      EventChallenge.find_or_create_by!(event: event, challenge: challenge) { |link| link.required = required }
      event
    end
  end
end
