class EventsController < ApplicationController
  def index
    @pagy, @events = pagy(
      Event.includes(:event_vote_count).order(starts_at: :asc),
      limit: 12
    )
    @user_votes = Vote.user_votes_by_event(
      clerk_user_id: current_user&.fetch(:clerk_user_id),
      event_ids: @events.map(&:id)
    ).to_h
    @recommendations = current_user ? Recommendation.for_user(current_user[:clerk_user_id]) : []
  end
end
