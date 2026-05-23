ENV["BUNDLE_GEMFILE"] ||= File.expand_path("../Gemfile", __dir__)

require "bundler/setup" # Set up gems listed in the Gemfile.

unless ENV.fetch("RAILS_ENV", ENV.fetch("RACK_ENV", "development")) == "production"
  require "dotenv"

  dotenv_env = ENV.fetch("RAILS_ENV", ENV.fetch("RACK_ENV", "development"))
  dotenv_files = [ ".env.#{dotenv_env}.local" ]
  dotenv_files << ".env.local" unless dotenv_env == "test"
  dotenv_files << ".env.#{dotenv_env}"
  dotenv_files << ".env"

  Dotenv.load(*dotenv_files)
end

require "bootsnap/setup" # Speed up boot time by caching expensive operations.
