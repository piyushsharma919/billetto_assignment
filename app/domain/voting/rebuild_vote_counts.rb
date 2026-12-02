module Voting
  class RebuildVoteCounts
    def call(event_id)
      event_store = Rails.configuration.event_store
      handler = UpdateVoteCounts.new
      replayed = 0

      ActiveRecord::Base.transaction do
        EventVoteCount.where(event_id: event_id).delete_all
        event_store.delete_stream("Processed$UpdateVoteCounts$#{event_id}")

        event_store.read.stream("Voting$Event$#{event_id}").each do |fact|
          handler.call(fact)
          replayed += 1
        end
      end

      replayed
    end
  end
end
