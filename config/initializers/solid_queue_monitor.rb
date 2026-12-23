# frozen_string_literal: true

# The monitor gem and its /solid_queue route exist in development only,
# so authentication is not needed.
if defined?(SolidQueueMonitor)
  SolidQueueMonitor.setup do |config|
    config.authentication_enabled = false
  end
end
