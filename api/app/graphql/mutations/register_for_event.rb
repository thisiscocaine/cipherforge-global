module Mutations
  class RegisterForEvent < BaseMutation
    argument :event_slug, String, required: true
    type Types::EventType
    def resolve(event_slug:)
      user = current_user!(context)
      event = CtfEvent.find_by!(slug: event_slug)
      raise GraphQL::ExecutionError, 'Registration is closed.' unless event.registration? || event.live?
      EventRegistration.find_or_create_by!(user: user, event: event) { |row| row.registered_at = Time.current }
      event
    end
  end
end
