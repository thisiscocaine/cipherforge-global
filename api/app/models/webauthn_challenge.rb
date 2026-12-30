class WebauthnChallenge < ApplicationRecord
  belongs_to :user, optional: true
  scope :unconsumed, -> { where(used_at: nil).where('expires_at > ?', Time.current) }
end
