namespace :billetto do
  desc "Fetch and import all public events from Billetto"
  task fetch_all_public_events: :environment do
    puts "Starting Import of all Billetto event ingestion"

    result = Billetto::ImportPublicEvents.new.call

    puts "Import completed - created: #{result[:created]}, updated: #{result[:updated]}, errors: #{result[:errors]}"
  rescue Billetto::Error => e
    puts "Import failed: #{e.message}"
  end
end
