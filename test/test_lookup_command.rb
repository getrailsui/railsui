# frozen_string_literal: true

require "test_helper"
require "open3"

# Runs the commands and the generator like an app does, in their own process.
# That matters, as they start with less of Rails loaded than the tests have.
class TestLookupCommand < Minitest::Test
  ROOT = Railsui::Engine.root

  def setup
    @app = Pathname(Dir.mktmpdir)
    write "config/application.rb", <<~RUBY
      require "rails"
      require "action_controller/railtie"
      require "propshaft"
      require "railsui"
      class LookupApp < Rails::Application
        config.root = #{@app.to_s.inspect}
        config.eager_load = false
        config.logger = Logger.new(nil)
        config.secret_key_base = "test"
      end
    RUBY
    write "config/environment.rb", "require_relative \"application\"\nRails.application.initialize!\n"
    write "config/railsui.yml", "theme: hound\n"
    write "bin/rails", <<~RUBY
      APP_PATH = File.expand_path("../config/application", __dir__)
      require "rails/commands"
    RUBY
    FileUtils.mkdir_p(@app.join("app/assets/stylesheets"))
    FileUtils.cp_r(ROOT.join("lib/generators/railsui/install/templates/themes/hound/stylesheets/railsui"), @app.join("app/assets/stylesheets"))
  end

  def teardown = FileUtils.rm_rf(@app)

  def test_list
    output, _, status = rails("railsui:list")
    assert_predicate status, :success?
    assert_match(/^components \(\d+\)/, output)

    output, = rails("railsui:list", "icons", "arrow")
    assert_includes output, "icons/arrow-left"
    refute_includes output, "icons/star"

    _, error, status = rails("railsui:list", "nothinghere")
    assert_equal 1, status.exitstatus
    assert_includes error, "Nothing found"
  end

  def test_show
    output, = rails("railsui:show", "button/base", "--format=erb")
    assert_includes output, %(<%= button_tag "Primary")
    refute_includes output, "<button"

    output, = rails("railsui:show", "modal")
    assert_includes output, "components/modal/base"

    _, error, status = rails("railsui:show", "modl")
    assert_equal 1, status.exitstatus
    assert_includes error, "components/modal/base"
  end

  def test_show_warns_about_examples_that_need_work
    output, = rails("railsui:show", "alert/with_list")
    assert_includes output, "Note: this ERB has a syntax error"

    output, = rails("railsui:show", "flash/dynamic")
    assert_includes output, %(no "alert" Stimulus controller)
  end

  def test_generator
    2.times do
      _, error, status = rails("generate", "railsui:ai")
      assert_predicate status, :success?, error
    end

    %w[AGENTS.md llms.txt .cursor/rules/railsui.mdc .claude/rules/railsui.md].each do |file|
      assert_equal 1, @app.join(file).read.scan("railsui:start").size, file
    end
  end

  def test_explains_that_rails_ui_is_not_installed
    @app.join("config/railsui.yml").delete

    [["railsui:list"], ["generate", "railsui:ai"]].each do |command|
      output, error, status = rails(*command)
      assert_equal 1, status.exitstatus
      assert_includes output + error, "rails railsui:install"
    end
    refute_path_exists @app.join("AGENTS.md")
  end

  private

  def rails(*arguments)
    Open3.capture3(RbConfig.ruby, "-I#{ROOT.join("lib")}", "bin/rails", *arguments, chdir: @app.to_s)
  end

  def write(file, text)
    path = @app.join(file)
    path.dirname.mkpath
    path.write(text)
  end
end
