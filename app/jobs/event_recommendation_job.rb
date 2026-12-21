class EventRecommendationJob < ApplicationJob
  queue_as :default

  URL = 'https://api.anthropic.com/v1/messages'.freeze

  def perform(event_id)
    puts "I am here in EventRecommendationJob"
    
    event = Event.find_by(id: event_id)

    raise ArgumentError, "No event found by the id #{event_id}" unless event.present?
    
    headers = {
      "x-api-key" => ENV.fetch("ANTHROPIC_API_KEYPAIR", ''),
      "Accept" => "application/json",
      "anthropic-version" => "2026-10-21"
    }

    puts "headers - #{headers}"

    json_body = {
      "model": "claude-opus-5-5", 
      "max_tokens": 1024,
      "messages": [
        {
          "role": "user", 
          "content": "Return Only Array of JSON of three recommendation of an fake events happening based on the event category #{event.category}. Recommended events must not be of a different age group. DO NOT SEND ANY TEST ONLY JSON PLEASE"
        }
      ]
    }

    puts  "json_body - #{json_body}"

    response = HTTParty.post(
      URL,
      headers: headers,
      body: json_body.to_json
    )
    
    puts "response --- #{response}"
    
    content = response["content"]
    content.each do |data|
      next unless data["type"] == 'text'
      
      @recommended_events = data["text"]
    end

    puts "recommended_events ---- #{@recommended_events}"

  rescue ArgumentError => e 
    puts "[EventRecommandation] - #{e.message}"
  rescue HTTParty::Error => e
    puts "Anthropic API request failed: #{e.message}"
  end
end