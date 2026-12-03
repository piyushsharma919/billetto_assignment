class Vote < ApplicationRecord
  belongs_to :event

  VOTE_TYPES = %w[upvote downvote].freeze

  validates :clerk_user_id, presence: true
  validates :vote_type, inclusion: { in: VOTE_TYPES }

  validates :clerk_user_id, uniqueness: { scope: :event_id }

  def self.user_votes_by_event(clerk_user_id:, event_ids:)
    return [] if clerk_user_id.nil?

    where(clerk_user_id: clerk_user_id, event_id: event_ids).pluck(:event_id, :vote_type)
  end
end
