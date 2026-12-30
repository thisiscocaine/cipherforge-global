class AbuseLimiter
  def self.enforce!(user:, bucket:, limit:, window:, ip: nil)
    slot = Time.at(Time.now.to_i / window * window).utc
    subject = if user
      "user:#{user.id}"
    else
      "ip:#{Digest::SHA256.hexdigest(ip.to_s)}"
    end
    key = Digest::SHA256.hexdigest("#{subject}:#{bucket}:#{slot.to_i}")
    counter = AbuseCounter.create_or_find_by!(counter_key: key, window_started_at: slot) { |row| row.count = 0 }
    counter.with_lock { counter.increment!(:count) }
    raise ChallengeEngine::Rejected, 'Too many attempts. Wait before trying again.' if counter.count > limit
  end
end
