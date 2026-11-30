ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"

Dir[Rails.root.join("test/support/**/*.rb")].sort.each { |file| require file }

module ActiveSupport
  class TestCase
    # Run tests in parallel with specified workers
    parallelize(workers: :number_of_processors)

    # Setup all fixtures in test/fixtures/*.yml for all tests in alphabetical order.
    fixtures :all

    # Add more helper methods to be used by all tests here...

    # The test environment's store is :null_store; flows that keep something in Rails.cache run on a real one for the block.
    def with_cache(store = ActiveSupport::Cache::MemoryStore.new)
      original = Rails.cache
      Rails.cache = store
      yield store
    ensure
      Rails.cache = original
    end
  end
end
