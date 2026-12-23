class Recommendation < ApplicationRecord
  belongs_to :event
  belongs_to :recommended_event, class_name: "Event"

  validates :clerk_user_id, :reason, presence: true

  def self.for_user(clerk_user_id)
    latest = where(clerk_user_id: clerk_user_id).order(:created_at, :id).last
    return none unless latest

    downvoted = Vote.where(clerk_user_id: clerk_user_id, vote_type: "downvote").select(:event_id)

    where(clerk_user_id: clerk_user_id, event_id: latest.event_id)
      .where.not(recommended_event_id: downvoted)
      .includes(:recommended_event)
  end
end
