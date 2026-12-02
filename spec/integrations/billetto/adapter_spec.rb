require "rails_helper"

RSpec.describe Billetto::Adapter do
  subject(:adapter) { described_class.new(client: client) }

  let(:client) { instance_double(Billetto::Client) }

  let(:raw_event) do
    {
      "id" => "event-1",
      "title" => "Jazz Night",
      "startdate" => "2030-12-01T18:00:00Z"
    }
  end

  def page(events, next_url: nil)
    { "data" => events, "has_more" => next_url.present?, "next_url" => next_url }
  end

  it "returns events mapped to our attributes" do
    allow(client).to receive(:get).and_return(page([ raw_event ]))

    events = adapter.public_events

    expect(events.size).to eq(1)
    expect(events.first[:external_id]).to eq("event-1")
    expect(events.first[:title]).to eq("Jazz Night")
  end

  it "requests the public events endpoint with a page limit" do
    allow(client).to receive(:get).and_return(page([]))

    adapter.public_events

    expect(client).to have_received(:get)
      .with("/public/events", params: { limit: 25 }, next_url: nil)
  end

  it "follows next_url until there are no more pages" do
    next_url = "https://billetto.dk/api/v3/public/events?limit=25&after=cursor-1"
    allow(client).to receive(:get).with(anything, params: anything, next_url: nil)
      .and_return(page([ raw_event ], next_url: next_url))
    allow(client).to receive(:get).with(anything, params: anything, next_url: next_url)
      .and_return(page([ raw_event.merge("id" => "event-2") ]))

    expect(adapter.public_events.pluck(:external_id)).to eq(%w[event-1 event-2])
  end

  it "raises when has_more is true but next_url is missing" do
    allow(client).to receive(:get)
      .and_return({ "data" => [ raw_event ], "has_more" => true, "next_url" => nil })

    expect { adapter.public_events }
      .to raise_error(Billetto::ApiError, "Billetto pagination URL is missing")
  end

  it "propagates API errors" do
    allow(client).to receive(:get).and_raise(Billetto::ApiError, "API request failed")

    expect { adapter.public_events }.to raise_error(Billetto::ApiError, "API request failed")
  end

  it "does not need an API key until it is used" do
    allow(ENV).to receive(:fetch).with("BILLETTO_API_KEYPAIR", "").and_return("")

    expect { described_class.new }.not_to raise_error
  end

  it "returns the same kind of data as the fake adapter" do
    allow(client).to receive(:get).and_return(page([ raw_event ]))

    expect(adapter.public_events).to be_an(Array)
    expect(Billetto::FakeAdapter.new.public_events).to be_an(Array)
  end
end
