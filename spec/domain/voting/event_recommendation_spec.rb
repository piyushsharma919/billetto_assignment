require "rails_helper"

RSpec.describe Voting::EventRecommendation do
  it "enqueues the job on upvote" do
    upvote = Voting::EventUpvoted.new(data: { event_id: 1, clerk_user_id: "u", previous_vote: nil })

    expect { described_class.new.call(upvote) }.to have_enqueued_job(EventRecommendationJob).with(1, "u")
  end
end
