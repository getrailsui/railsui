# frozen_string_literal: true

ENV["RAILS_ENV"] = "test"

$LOAD_PATH.unshift File.expand_path("../lib", __dir__)

require "logger"
require "tmpdir"
require "fileutils"
require "rails"
require "action_controller/railtie"
require "action_mailer/railtie"
require "propshaft"
require "railsui"
require "minitest/autorun"

# A minimal host app, rooted in a temporary directory so that tests can create files in it
class TestApp < Rails::Application
  config.root = Dir.mktmpdir("railsui-test")
  config.eager_load = false
  config.logger = Logger.new(nil)
  config.secret_key_base = "test"
  config.action_mailer.delivery_method = :test
  config.action_mailer.default_url_options = { host: "example.com" }
end

Minitest.after_run { FileUtils.rm_rf(TestApp.root) }

TestApp.initialize!
