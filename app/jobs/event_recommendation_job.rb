class EventRecommendationJob < ApplicationJob
  queue_as :default

  URL = "https://api.anthropic.com/v1/messages".freeze

  retry_on HTTParty::Error, Timeout::Error, wait: 5.seconds, attempts: 3

  def perform(event_id)
    event = Event.find(event_id)

    headers = {
      "x-api-key" => ENV.fetch("ANTHROPIC_API_KEYPAIR", ""),
      "anthropic-version" => "2023-06-01",
      "content-type" => "application/json"
    }

    body = {
      model: "claude-opus-5-5",
      max_tokens: 1024,
      system: [
        {
          "text": "Reply with only a JSON array",
          "type": "text"
        }
      ],
      messages: [
        {
          role: "user",
          content: prompt(event)
        }
      ]
    }

    puts "---- body #{body}----"

    response = HTTParty.post(
      URL,
      headers: headers,
      body: body.to_json
    )

    unless response.success?
      raise HTTParty::Error, "Anthropic API failed with HTTP #{response.code}" if response.code == 429 || response.code >= 500

      puts "[EventRecommendation] Anthropic API rejected the request with HTTP #{response.code}"
      return
    end

    recommended_events = response["content"].find { |data| data["type"] == "text" }["text"]

    puts "[EventRecommendation]: #{recommended_events}"
    recommended_events
  rescue ActiveRecord::RecordNotFound
    puts "[EventRecommendation] No event found with id #{event_id}"
  end

  private

  def prompt(event)
    "Suggest three recommend events based upon this event data:" \
    "Title: #{event.title}, Description: #{event.description.to_s.truncate(500)}, " \
    "Category: #{event.category} / #{event.subcategory} & City: #{event.city} \n" \
    "First work out the likely target age group (kids, teens, adults, all ages)." \
    "Then suggest 3 fictional events for that same age group." \
    "Return only a JSON array of 3 objects with the keys " \
    '"title", "description" and "age_group". No other text.'
  end
end
