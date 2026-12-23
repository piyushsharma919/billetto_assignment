class EventRecommendationJob < ApplicationJob
  queue_as :default

  URL = "https://api.anthropic.com/v1/messages".freeze
  SHORTLIST_SIZE = 20

  retry_on HTTParty::Error, Timeout::Error, wait: 5.seconds, attempts: 3

  def perform(event_id, clerk_user_id)
    event = Event.find(event_id)
    shortlist = shortlist_for(event, clerk_user_id)

    if shortlist.empty?
      puts "[EventRecommendation] No events to recommend for event #{event.id}"
      return
    end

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
          content: prompt(event, shortlist)
        }
      ]
    }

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

    text = response["content"].find { |data| data["type"] == "text" }["text"]
    picks = JSON.parse(text[/\[.*\]/m] || "[]")

    picks = picks.select { |pick| shortlist.key?(pick["event_id"]) && pick["reason"].present? }
                 .uniq { |pick| pick["event_id"] }.first(3)

    picks.each do |pick|
      Recommendation.find_or_create_by!(
        clerk_user_id: clerk_user_id,
        event_id: event.id,
        recommended_event_id: pick["event_id"]
      ) { |recommendation| recommendation.reason = pick["reason"] }
    end

    puts "[EventRecommendation] event=#{event.id} recommended=#{picks.map { |pick| pick['event_id'] }}"
    picks
  rescue ActiveRecord::RecordNotFound
    puts "[EventRecommendation] No event found with id #{event_id}"
  rescue JSON::ParserError
    puts "[EventRecommendation] Could not read the recommendations for event #{event_id}"
  end

  private

  def shortlist_for(event, clerk_user_id)
    downvoted = Vote.where(clerk_user_id: clerk_user_id, vote_type: "downvote").select(:event_id)

    Event.where(category: event.category)
         .where("starts_at > ?", Time.current)
         .where.not(id: event.id)
         .where.not(id: downvoted)
         .order(:starts_at)
         .limit(SHORTLIST_SIZE)
         .index_by(&:id)
  end

  def prompt(event, shortlist)
    candidates = shortlist.values.map do |candidate|
      {
        event_id: candidate.id,
        title: candidate.title,
        description: candidate.description.to_s.truncate(200),
        category: "#{candidate.category} / #{candidate.subcategory}",
        city: candidate.city
      }
    end

    "The user liked this event: " \
    "Title: #{event.title}, Description: #{event.description.to_s.truncate(500)}, " \
    "Category: #{event.category} / #{event.subcategory}, City: #{event.city}.\n" \
    "Choose up to three events from this list that suit this user: #{candidates.to_json}\n" \
    "Only choose adult-oriented (18+) events, whatever the liked event was. " \
    "Judge this from the title, description and category, and leave out any event where it is unclear. " \
    "Return only a JSON array of objects with the keys \"event_id\" (an id from the list) " \
    "and \"reason\" (one short sentence on why it suits the user, based on the event they liked). " \
    "No other text."
  end
end
