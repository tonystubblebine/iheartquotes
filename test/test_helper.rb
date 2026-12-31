ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"

module ActiveSupport
  class TestCase
    # Run tests in parallel with specified workers
    parallelize(workers: :number_of_processors)

    # Setup all fixtures in test/fixtures/*.yml for all tests in alphabetical order.
    fixtures :all

    # A quote that may duplicate an existing one, as the legacy import produced.
    # (Without a text_key, the uniqueness check has nothing to compare.)
    def create_copy!(**attributes)
      Quote.create!(**attributes).tap { |quote| quote.update_columns(text_key: nil) }
    end
  end
end
