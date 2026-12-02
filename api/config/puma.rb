# frozen_string_literal: true

workers Integer(ENV['WEB_CONCURRENCY'] || 2)
threads_count = Integer(ENV['RAILS_MAX_THREADS'] || 5)
threads threads_count, threads_count

preload_app!

# preload_app! loads the application in the master, and loading it opens a
# PostgreSQL connection (ROM infers the schema). Forked workers would inherit
# that socket and share one database session. Close it before forking; Sequel
# reconnects lazily, so each worker opens its own connections on first use.
before_fork do
  MAIN_CONTAINER.gateways[:default].disconnect if defined?(MAIN_CONTAINER)
end

rackup      DefaultRackup
port        ENV['PORT']     || 3000
environment ENV['RACK_ENV'] || 'development'
