require "rails_helper"

RSpec.describe Billetto::ImportPublicEvents do
  subject(:import) { described_class.new(adapter: fake_adapter).call }

  let(:fake_adapter) { instance_double(Billetto::FakeAdapter, public_events: events) }
  let(:events) do
    [
      { source: "billetto", external_id: "event-1", title: "Jazz Night", starts_at: 1.day.from_now },
      { source: "billetto", external_id: "event-2", title: "Rock Concert", starts_at: 2.days.from_now }
    ]
  end

  it "creates the events" do
    expect { import }.to change(Event, :count).by(2)
  end

  it "reports created events on the first run" do
    expect(import).to eq(errors: 0, created: 2, updated: 0)
  end

  it "updates existing events instead of duplicating them" do
    create(:event, source: "billetto", external_id: "event-1", title: "Old title")

    expect { import }.to change(Event, :count).by(1)
    expect(Event.find_by!(source: "billetto", external_id: "event-1").title).to eq("Jazz Night")
  end

  it "counts an invalid event as an error and keeps importing" do
    events.first[:title] = nil

    expect(import).to eq(errors: 1, created: 1, updated: 0)
    expect(Event.exists?(external_id: "event-2")).to be(true)
  end
end
