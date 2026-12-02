module Billetto
  class FakeAdapter
    def public_events
      [
        {
          source: "billetto",
          external_id: "fake-1",
          title: "Fake Jazz Night",
          description: "A fake event for tests",
          starts_at: 1.week.from_now,
          ends_at: 1.week.from_now + 2.hours,
          city: "Copenhagen",
          country: "Denmark"
        },
        {
          source: "billetto",
          external_id: "fake-2",
          title: "Fake Rock Concert",
          starts_at: 2.weeks.from_now
        }
      ]
    end
  end
end
