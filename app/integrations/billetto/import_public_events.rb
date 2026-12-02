module Billetto
  class ImportPublicEvents
    def initialize(adapter: Rails.configuration.billetto)
      @adapter = adapter
    end

    def call
      result = { errors: 0, created: 0, updated: 0 }

      @adapter.public_events.each { |attributes| import(attributes, result) }

      Rails.logger.info(
        "[Billetto::ImportPublicEvents] Total processed: #{result.values.sum}. " \
        "Created: #{result[:created]}, updated: #{result[:updated]}, errored: #{result[:errors]}"
      )

      result
    end

    private

    def import(attributes, result)
      outcome = Events::CreateOrUpdate.call(attributes: attributes)

      result[outcome.created? ? :created : :updated] += 1
    rescue StandardError => e
      result[:errors] += 1

      Rails.logger.error(
        "[Billetto::ImportPublicEvents] Failed to import event " \
        "#{attributes[:external_id]}: #{e.class} - #{e.message}"
      )
    end
  end
end
