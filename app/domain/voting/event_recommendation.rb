module Voting
  class EventRecommendation
    include Handler

    subscribes_to EventUpvoted

    def call(event)
      data = event.data.with_indifferent_access

      EventRecommendationJob.perform_later(data.fetch(:event_id), data.fetch(:clerk_user_id))
    end
  end
end
