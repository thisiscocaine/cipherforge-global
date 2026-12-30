module Mutations
  class CreateEvent < BaseMutation
    argument :slug, String, required: true
    argument :title, String, required: true
    argument :summary, String, required: false
    argument :status, String, required: false, default_value: 'draft'
    type Types::EventType
    def resolve(**args)
      admin!(context)
      CtfEvent.create!(slug: args[:slug].parameterize, title: args[:title].strip, summary: args[:summary], status: args[:status])
    rescue ActiveRecord::RecordInvalid => e
      raise GraphQL::ExecutionError, e.record.errors.full_messages.to_sentence
    end
  end
end
