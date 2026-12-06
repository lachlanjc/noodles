require_relative 'boot'

require 'rails/all'

# Require the gems listed in Gemfile, including any gems
# you've limited to :test, :development, or :production.
Bundler.require(*Rails.groups)

module Noodles
  class Application < Rails::Application
    # Initialize configuration defaults for Rails 6.0 (enables Zeitwerk autoloading).
    config.load_defaults 6.0
    # Keep disabled during Phase 3 so rollback to Rails 5.2 preserves session compatibility; remove in Phase 4.
    config.action_dispatch.use_cookies_with_metadata = false

    # Settings in config/environments/* take precedence over those specified here.
    # Application configuration should go into files in config/initializers
    # -- all .rb files in that directory are automatically loaded.
    config.active_job.queue_adapter = :delayed_job
  end
end
