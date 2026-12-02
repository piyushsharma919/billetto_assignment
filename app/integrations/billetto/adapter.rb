module Billetto
  class Adapter
    ENDPOINT = "/public/events"
    LIMIT = 25

    def initialize(client: nil)
      @client = client
    end

    def public_events
      events = []
      next_url = nil

      loop do
        page = client.get(ENDPOINT, params: { limit: LIMIT }, next_url: next_url)

        events.concat(page.fetch("data").map { |raw_event| EventMapper.call(raw_data: raw_event) })

        break unless page["has_more"]

        next_url = page["next_url"]
        raise ApiError, "Billetto pagination URL is missing" if next_url.blank?
      end

      events
    end

    private

    def client
      @client ||= Client.new
    end
  end
end
