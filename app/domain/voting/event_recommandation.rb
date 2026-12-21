module Voting
  class EventRecommandation
    include Handler

    subscribes_to EventUpvoted

    def call(event)   
      event_id = event.data.with_indifferent_access.fetch(:event_id)

      EventRecommendationJob.perform_later(event_id)
    end
  end
end