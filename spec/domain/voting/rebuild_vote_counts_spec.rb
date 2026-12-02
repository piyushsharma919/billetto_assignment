require "rails_helper"

RSpec.describe Voting::RebuildVoteCounts do
  subject(:rebuild) { described_class.new.call(jazz_night.id) }

  let(:jazz_night) { create(:event) }
  let(:rock_concert) { create(:event) }
  let(:command_bus) { Rails.configuration.command_bus }

  def vote(event, user, type)
    command_bus.call(Voting::CastVote.new(event_id: event.id, clerk_user_id: user, vote_type: type))
  end

  before do
    vote(jazz_night, "user_1", "upvote")
    vote(jazz_night, "user_2", "upvote")
    vote(jazz_night, "user_3", "downvote")
    vote(jazz_night, "user_2", "downvote")
    vote(rock_concert, "user_1", "upvote")
  end

  it "replays the vote events, taking changed votes into account" do
    rebuild

    expect(EventVoteCount.find_by!(event: jazz_night)).to have_attributes(upvotes_count: 1, downvotes_count: 2)
  end

  it "leaves the counts of other events alone" do
    EventVoteCount.where(event: rock_concert).update_all(upvotes_count: 99)

    rebuild

    expect(EventVoteCount.find_by!(event: rock_concert).upvotes_count).to eq(99)
  end

  it "fixes counts that are wrong" do
    EventVoteCount.where(event: jazz_night).update_all(upvotes_count: 99, downvotes_count: 99)

    rebuild

    expect(EventVoteCount.find_by!(event: jazz_night)).to have_attributes(upvotes_count: 1, downvotes_count: 2)
  end

  it "recreates counts that were deleted" do
    EventVoteCount.where(event: jazz_night).delete_all

    expect { rebuild }.to change(EventVoteCount, :count).from(1).to(2)
  end

  it "gives the same result when run twice" do
    rebuild

    expect { rebuild }.not_to change { EventVoteCount.order(:event_id).pluck(:event_id, :upvotes_count, :downvotes_count) }
  end

  it "returns the number of vote events replayed" do
    expect(rebuild).to eq(4)
  end
end
