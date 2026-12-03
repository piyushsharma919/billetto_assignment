namespace :voting do
  desc "Rebuild vote counts for event"
  task :rebuild_vote_counts, [ :event_id ] => :environment do |_task, args|
    event_id = args.fetch(:event_id)
    replayed = Voting::RebuildVoteCounts.new.call(event_id)

    puts "Replayed Total of #{replayed} vote events for event #{event_id}"
  end
end
