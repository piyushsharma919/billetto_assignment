require "rails_helper"

RSpec.describe Vote do
  subject(:vote) { build(:vote) }

  describe "associations" do
    it { is_expected.to belong_to(:event) }
  end

  describe "validations" do
    it { is_expected.to validate_presence_of(:clerk_user_id) }

    it do
      is_expected.to validate_inclusion_of(:vote_type)
        .in_array(%w[upvote downvote])
    end

    it do
      is_expected.to validate_uniqueness_of(:clerk_user_id)
        .scoped_to(:event_id)
    end
  end

  describe ".user_votes_by_event" do
    let(:event) { create(:event) }
    let(:other_event) { create(:event) }

    before do
      create(:vote, event: event, clerk_user_id: "user_1", vote_type: "upvote")
      create(:vote, event: event, clerk_user_id: "user_2", vote_type: "downvote")
      create(:vote, event: other_event, clerk_user_id: "user_1", vote_type: "downvote")
    end

    it "returns the user's vote for each of the given events" do
      result = described_class.user_votes_by_event(clerk_user_id: "user_1", event_ids: [ event.id ])

      expect(result).to eq([ [ event.id, "upvote" ] ])
    end

    it "returns an empty hash without a user" do
      result = described_class.user_votes_by_event(clerk_user_id: nil, event_ids: [ event.id ])

      expect(result).to eq([])
    end
  end
end
