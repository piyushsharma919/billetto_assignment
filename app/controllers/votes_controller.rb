class VotesController < ApplicationController
  before_action :authenticate_user!

  def create
    command_bus.call(
      Voting::CastVote.new(
        event_id: params[:event_id],
        clerk_user_id: current_user[:clerk_user_id],
        vote_type: params[:vote_type]
      )
    )

    redirect_back(
      fallback_location: root_path,
      notice: "Your vote has been recorded."
    )
  rescue ActiveRecord::RecordNotFound
    redirect_back(
      fallback_location: root_path,
      alert: "Event not found."
    )
  rescue ArgumentError => e
    redirect_back(
      fallback_location: root_path,
      alert: e.message
    )
  end

  def destroy
    command_bus.call(
      Voting::RemoveVote.new(
        event_id: params[:event_id],
        clerk_user_id: current_user[:clerk_user_id]
      )
    )

    redirect_back(
      fallback_location: root_path,
      notice: "Your vote has been removed.",
      status: :see_other
    )
  rescue ActiveRecord::RecordNotFound
    redirect_back(
      fallback_location: root_path,
      alert: "Event not found.",
      status: :see_other
    )
  rescue ArgumentError => e
    redirect_back(
      fallback_location: root_path,
      alert: e.message,
      status: :see_other
    )
  end
end
