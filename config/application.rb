require_relative "boot"

require "rails"
# Pick the frameworks you want:
require "active_model/railtie"
require "active_job/railtie"
require "active_record/railtie"
# require "active_storage/engine"
require "action_controller/railtie"
# require "action_mailer/railtie"
# require "action_mailbox/engine"
# require "action_text/engine"
require "action_view/railtie"
# require "action_cable/engine"
require "rails/test_unit/railtie"

# Require the gems listed in Gemfile, including any gems
# you've limited to :test, :development, or :production.
Bundler.require(*Rails.groups)

module Iheartquotes
  class Application < Rails::Application
    # "More like this" on quote pages. Turn off (SIMILAR_QUOTES=off) while embeddings are
    # being rebuilt and the vector index is missing, or the searches are very slow.
    # Category pages with fewer quotes than this are thin content: noindex, and left out of the sitemap.
    config.x.min_indexable_tag_quotes = 5

    config.x.similar_quotes = ENV.fetch("SIMILAR_QUOTES", "on") != "off"

    # The MCP server's "find quotes by meaning" tool turns the visitor's text into an embedding, which
    # costs money: at most this many a day across everyone, and this many a day from one address.
    config.x.embedding_limit_per_day = ENV.fetch("MCP_EMBEDDINGS_PER_DAY", "1000").to_i
    config.x.embedding_limit_per_ip = ENV.fetch("MCP_EMBEDDINGS_PER_IP", "50").to_i

    # Where takedown notices and questions go (shown on the terms page). Set CONTACT_EMAIL.
    config.x.contact_email = ENV["CONTACT_EMAIL"].presence

    # Initialize configuration defaults for originally generated Rails version.
    config.load_defaults 8.1

    # Please, add to the `ignore` list any other `lib` subdirectories that do
    # not contain `.rb` files, or that should not be reloaded or eager loaded.
    # Common ones are `templates`, `generators`, or `middleware`, for example.
    config.autoload_lib(ignore: %w[assets tasks])

    # Configuration for the application, engines, and railties goes here.
    #
    # These settings can be overridden in specific environments using the files
    # in config/environments, which are processed later.
    #
    # config.time_zone = "Central Time (US & Canada)"
    # config.eager_load_paths << Rails.root.join("extras")

    # Don't generate system test files.
    config.generators.system_tests = nil
  end
end
