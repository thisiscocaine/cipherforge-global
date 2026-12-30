module Types
  class QueryType < BaseObject
    field :dashboard, DashboardType, null: false
    field :me, UserType, null: false
    field :events, [EventType], null: false
    field :challenges, [ChallengeType], null: false do
      argument :event_slug, String, required: false
    end
    field :leaderboard, [LeaderboardEntryType], null: false do
      argument :limit, Integer, required: false, default_value: 50
    end
    field :hall_of_fame, [HallEntryType], null: false do
      argument :limit, Integer, required: false, default_value: 50
    end
    field :my_certificates, [CertificateType], null: false
    field :my_passkeys, [PasskeyType], null: false
    field :my_team, TeamType, null: true
    field :organizer_events, [EventType], null: false
    field :challenge_catalogue, [ChallengeType], null: false

    def dashboard = {}
    def me = context[:current_user]
    def events = CtfEvent.where(status: %w[registration live ended]).order(starts_at: :desc).limit(100)
    def challenges(event_slug: nil)
      return Challenge.none if event_slug.blank?
      event = CtfEvent.find_by(slug: event_slug, status: 'live')
      return Challenge.none unless event
      context[:challenge_event_id] = event.id
      event.challenges.where(active: true).distinct.includes(:solves)
    end
    def leaderboard(limit: 50)
      safe_limit = [[limit.to_i, 1].max, 100].min
      User.joins(:solves).group('users.id','users.handle').select('users.id, users.handle, SUM(solves.points_awarded) AS total_points, COUNT(solves.id) AS total_solves').order(Arel.sql('total_points DESC')).limit(safe_limit).each_with_index.map { |r,i| {rank:i+1,handle:r.handle,points:r.total_points.to_i,solves:r.total_solves.to_i} }
    end
    def hall_of_fame(limit: 50)
      safe_limit = [[limit.to_i, 1].max, 100].min
      users = User.joins(:certificates).distinct.includes(:solves, :certificates).to_a
      users.sort_by! { |user| [-user.certificates.size, -user.total_points, user.handle.downcase] }
      users.first(safe_limit).each_with_index.map { |user, index| { rank: index + 1, handle: user.handle, points: user.total_points, completed_events: user.certificates.size } }
    end
    def my_certificates = context[:current_user].certificates.includes(:event).order(issued_at: :desc)
    def my_passkeys = context[:current_user].passkeys.order(created_at: :desc)
    def my_team = context[:current_user].team
    def organizer_events
      raise GraphQL::ExecutionError, 'Administrator permission required.' unless context[:current_user].role == 'admin'
      CtfEvent.order(created_at: :desc)
    end
    def challenge_catalogue
      raise GraphQL::ExecutionError, 'Administrator permission required.' unless context[:current_user].role == 'admin'
      Challenge.order(category: :asc, difficulty: :desc, title: :asc)
    end
  end
end
