module Mutations
  class SetEventStatus < BaseMutation
    argument :event_slug, String, required: true
    argument :status, String, required: true
    type Types::EventType
    ALLOWED_TRANSITIONS = { 'draft' => %w[registration], 'registration' => %w[live draft], 'live' => %w[ended], 'ended' => [] }.freeze
    def resolve(event_slug:, status:)
      admin!(context)
      event = CtfEvent.find_by!(slug: event_slug)
      unless CtfEvent.statuses.key?(status) && (event.status == status || ALLOWED_TRANSITIONS.fetch(event.status).include?(status))
        raise GraphQL::ExecutionError, 'Invalid event status transition.'
      end
      if %w[registration live].include?(status)
        required = event.event_challenges.where(required: true)
        raise GraphQL::ExecutionError, 'Attach at least one required challenge before opening an event.' if required.none?
        if required.joins(:challenge).where(challenges: { flag_hmac: nil }).exists?
          raise GraphQL::ExecutionError, 'Every required challenge needs a configured flag before opening registration or launching the event.'
        end
      end
      event.update!(status: status)
      event
    end
  end
end
