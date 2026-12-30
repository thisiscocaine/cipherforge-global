module Types
  class DashboardType < BaseObject
    field :me, UserType, null: false
    field :points, Integer, null: false
    field :solves, Integer, null: false
    field :rank, Integer, null: true
    field :events_played, Integer, null: false
    field :certificates, Integer, null: false
    field :passkeys, [PasskeyType], null: false
    field :events, [EventType], null: false
    field :my_team, TeamType, null: true
    field :challenges, [ChallengeType], null: false
    field :leaderboard, [LeaderboardEntryType], null: false
    field :hall_of_fame, [HallEntryType], null: false
    field :certificates_list, [CertificateType], null: false

    def points = context[:current_user].total_points
    def solves = context[:current_user].total_solves
    def rank
      ids = Solve.joins(:user).group('users.id').order(Arel.sql('SUM(solves.points_awarded) DESC')).count('solves.id').keys
      position = ids.index(context[:current_user].id)
      position ? position + 1 : nil
    end
    def events_played = EventRegistration.where(user: context[:current_user]).count
    def certificates = context[:current_user].certificates.count
    def passkeys = context[:current_user].passkeys.order(created_at: :desc)
    def events = CtfEvent.where(status: %w[registration live ended]).order(starts_at: :desc).limit(50)
    def my_team = context[:current_user].team
    def challenges
      CtfEvent.where(status: 'live').joins(:challenges).distinct.includes(:challenges).flat_map(&:challenges).uniq
    end
    def leaderboard
      User.joins(:solves).group('users.id','users.handle').select('users.id, users.handle, SUM(solves.points_awarded) AS total_points, COUNT(solves.id) AS total_solves').order(Arel.sql('total_points DESC')).limit(20).each_with_index.map { |r,i| {rank:i+1,handle:r.handle,points:r.total_points.to_i,solves:r.total_solves.to_i} }
    end
    def hall_of_fame
      users = User.joins(:certificates).distinct.includes(:solves, :certificates).to_a
      users.sort_by! { |user| [-user.certificates.size, -user.total_points, user.handle.downcase] }
      users.first(20).each_with_index.map { |user, index| { rank: index + 1, handle: user.handle, points: user.total_points, completed_events: user.certificates.size } }
    end
    def certificates_list = context[:current_user].certificates.includes(:event).order(issued_at: :desc)
  end
end
