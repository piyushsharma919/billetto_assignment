require "rails_helper"

RSpec.describe Voting::RemoveVote do
  let(:event) { create(:event) }
  let(:command_bus) { Rails.configuration.command_bus }
  let(:stream) { Rails.configuration.event_store.read.stream("Voting$Event$#{event.id}") }

  def cast(user, type)
    command_bus.call(Voting::CastVote.new(event_id: event.id, clerk_user_id: user, vote_type: type))
  end

  def remove_vote(user)
    command_bus.call(described_class.new(event_id: event.id, clerk_user_id: user))
  end

  def counts
    EventVoteCount.find_by!(event: event)
  end

  before do
    cast("user_1", "upvote")
    cast("user_2", "downvote")
  end

  it "deletes only that user's vote" do
    remove_vote("user_1")

    expect(Vote.pluck(:clerk_user_id)).to eq([ "user_2" ])
  end

  it "publishes VoteRemoved with the removed vote" do
    remove_vote("user_1")

    published = stream.to_a.last
    expect(published).to be_a(Voting::VoteRemoved)
    expect(published.data.with_indifferent_access[:previous_vote]).to eq("upvote")
  end

  it "decrements only the removed vote type" do
    remove_vote("user_2")

    expect(counts).to have_attributes(upvotes_count: 1, downvotes_count: 0)
  end

  it "rejects removing twice without changing anything" do
    remove_vote("user_1")

    expect { remove_vote("user_1") }.to raise_error(ArgumentError, "You have not voted on this event.")
    expect(counts).to have_attributes(upvotes_count: 0, downvotes_count: 1)
    expect(stream.count).to eq(3)
  end

  it "allows voting again afterwards" do
    remove_vote("user_1")
    cast("user_1", "downvote")

    expect(counts).to have_attributes(upvotes_count: 0, downvotes_count: 2)
  end
end
