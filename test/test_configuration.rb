# frozen_string_literal: true

require "test_helper"

class TestConfiguration < Minitest::Test
  def setup
    @original = Railsui.config
    FileUtils.mkdir_p(Rails.root.join("config"))
    FileUtils.mkdir_p(Rails.root.join("app/assets/tailwind"))
    FileUtils.touch(Rails.root.join("app/assets/tailwind/application.css"))
  end

  def teardown
    Railsui.config = @original
    FileUtils.rm_f(Railsui::Configuration.config_path)
    FileUtils.rm_rf(Rails.root.join("app/assets/tailwind"))
  end

  # Building here too would compile the CSS of the old theme first
  def test_update_leaves_the_css_build_to_the_generator
    commands = record_commands { Railsui::Configuration.update(theme: "shepherd") }

    assert_equal ["rails g railsui:update"], commands
    assert_equal "shepherd", Railsui::Configuration.load!.theme
  end

  def test_save_builds_the_css
    commands = record_commands { Railsui::Configuration.new(theme: "hound").save }

    assert_equal ["rails tailwindcss:build"], commands
  end

  private

  def record_commands
    commands = []
    original = Railsui.method(:run_command)
    Railsui.define_singleton_method(:run_command) { |command| commands << command }
    yield
    commands
  ensure
    Railsui.define_singleton_method(:run_command, original)
  end
end
