require "rails_helper"

RSpec.describe Recommendation do
  describe ".for_user" do
    let(:liked) { create(:event) }
    let(:first_pick) { create(:event) }
    let(:second_pick) { create(:event) }

    it "returns the recommendations of the latest upvote only" do
      older = create(:recommendation, clerk_user_id: "u1", created_at: 2.days.ago)
      newer = create(:recommendation, clerk_user_id: "u1", event: liked, recommended_event: first_pick)

      expect(described_class.for_user("u1")).to contain_exactly(newer)
      expect(described_class.for_user("u1")).not_to include(older)
    end

    it "hides events the user downvoted after they were recommended" do
      create(:recommendation, clerk_user_id: "u1", event: liked, recommended_event: first_pick)
      kept = create(:recommendation, clerk_user_id: "u1", event: liked, recommended_event: second_pick)
      create(:vote, clerk_user_id: "u1", event: first_pick, vote_type: "downvote")

      expect(described_class.for_user("u1")).to contain_exactly(kept)
    end

    it "does not show other users' recommendations" do
      create(:recommendation, clerk_user_id: "u2")

      expect(described_class.for_user("u1")).to be_empty
    end
  end

  it "does not allow the same recommendation twice" do
    existing = create(:recommendation)

    expect {
      described_class.create!(
        clerk_user_id: existing.clerk_user_id, event: existing.event,
        recommended_event: existing.recommended_event, reason: "again"
      )
    }.to raise_error(ActiveRecord::RecordNotUnique)
  end
end
