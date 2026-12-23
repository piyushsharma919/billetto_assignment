require "rails_helper"

RSpec.describe EventRecommendationJob do
  let(:event) { create(:event, category: "music") }
  let(:text) { '[{"title":"A","description":"B","age_group":"adults"}]' }

  def stub_response(code:, content: [])
    response = double(code: code, success?: code == 200)
    allow(response).to receive(:[]).with("content").and_return(content)
    allow(HTTParty).to receive(:post).and_return(response)
  end

  it "returns the recommended events" do
    stub_response(code: 200, content: [ { "type" => "text", "text" => text } ])

    expect { expect(described_class.perform_now(event.id)).to eq(text) }.to output(/#{Regexp.escape(text)}/).to_stdout
  end

  it "retries when the API is down" do
    stub_response(code: 500)

    expect { described_class.perform_now(event.id) }.to have_enqueued_job(described_class)
  end

  it "retries when the request times out" do
    allow(HTTParty).to receive(:post).and_raise(Net::ReadTimeout)

    expect { described_class.perform_now(event.id) }.to have_enqueued_job(described_class)
  end

  it "does not retry when the request is rejected" do
    stub_response(code: 401)

    expect { expect(described_class.perform_now(event.id)).to be_nil }.to output(/HTTP 401/).to_stdout
    expect(described_class).not_to have_been_enqueued
  end

  it "does nothing when the event does not exist" do
    expect(HTTParty).not_to receive(:post)

    expect { described_class.perform_now(0) }.to output(/No event found/).to_stdout
  end
end
