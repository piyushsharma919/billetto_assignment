require "rails_helper"

RSpec.describe EventRecommendationJob do
  let(:event) { create(:event, category: "music") }
  let!(:candidate) { create(:event, category: "music", title: "Jazz Night") }
  let!(:other_candidate) { create(:event, category: "music", title: "Rock Night") }
  let(:user) { "clerk_user_1" }

  def stub_response(code: 200, picks: [])
    response = double(code: code, success?: code == 200)
    content = [ { "type" => "text", "text" => picks.to_json } ]
    allow(response).to receive(:[]).with("content").and_return(content)
    allow(HTTParty).to receive(:post).and_return(response)
  end


  def run
    described_class.perform_now(event.id, user)
  end

  it "saves the picks with their reasons" do
    stub_response(picks: [ { event_id: candidate.id, reason: "Another live night." } ])

    expect { run }.to output(/recommended=\[#{candidate.id}\]/).to_stdout
    expect(Recommendation.where(clerk_user_id: user).pluck(:event_id, :recommended_event_id, :reason))
      .to eq([ [ event.id, candidate.id, "Another live night." ] ])
  end

  it "does not save duplicates when the job runs again" do
    stub_response(picks: [ { event_id: candidate.id, reason: "Another live night." } ])

    expect { 2.times { run } }.to output.to_stdout
    expect(Recommendation.count).to eq(1)
  end

  it "ignores ids that are not in the shortlist" do
    stub_response(picks: [ { event_id: 0, reason: "Made up." }, { event_id: event.id, reason: "The liked one." } ])

    expect { run }.to output.to_stdout
    expect(Recommendation.count).to eq(0)
  end

  it "only sends upcoming events without the liked and downvoted ones" do
    create(:event, category: "music", title: "Past Night", starts_at: 2.days.ago, ends_at: 1.day.ago)
    create(:event, category: "sport", title: "Football")
    disliked = create(:event, category: "music", title: "Disliked Night")
    create(:vote, event: disliked, clerk_user_id: user, vote_type: "downvote")
    sent = nil
    allow(HTTParty).to receive(:post) do |_url, options|
      sent = JSON.parse(options[:body]).dig("messages", 0, "content")
      double(code: 200, success?: true, :[] => [ { "type" => "text", "text" => "[]" } ])
    end

    expect { run }.to output.to_stdout
    expect(sent).to include("Jazz Night", "Rock Night")
    expect(sent).not_to include("Past Night", "Football", "Disliked Night")
    expect(sent).to include("18+")
  end

  it "does not call the API when there is nothing to recommend" do
    Event.where.not(id: event.id).destroy_all
    expect(HTTParty).not_to receive(:post)

    expect { run }.to output(/No events to recommend/).to_stdout
  end

  it "retries when the API is down" do
    stub_response(code: 500)

    expect { run }.to have_enqueued_job(described_class)
  end

  it "retries when the request times out" do
    allow(HTTParty).to receive(:post).and_raise(Net::ReadTimeout)

    expect { run }.to have_enqueued_job(described_class)
  end

  it "does not retry when the request is rejected" do
    stub_response(code: 401)

    expect { expect(run).to be_nil }.to output(/HTTP 401/).to_stdout
    expect(described_class).not_to have_been_enqueued
  end

  it "does nothing when the event does not exist" do
    expect(HTTParty).not_to receive(:post)

    expect { described_class.perform_now(0, user) }.to output(/No event found/).to_stdout
  end
end
