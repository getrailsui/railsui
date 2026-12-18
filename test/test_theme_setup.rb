# frozen_string_literal: true

require "test_helper"

class TestThemeSetup < Minitest::Test
  LOCKFILES = {
    "yarn.lock" => "yarn",
    "package-lock.json" => "npm",
    "pnpm-lock.yaml" => "pnpm",
    "bun.lock" => "bun",
    "bun.lockb" => "bun"
  }.freeze

  def setup
    @setup = Object.new.extend(Railsui::ThemeSetup)
  end

  def teardown
    FileUtils.rm_f([*LOCKFILES.keys, "package.json"].map { |file| Rails.root.join(file) })
  end

  LOCKFILES.each do |file, package_manager|
    define_method(:"test_detects_#{package_manager}_from_#{file}") do
      FileUtils.touch(Rails.root.join(file))

      assert_equal package_manager, @setup.detect_package_manager
    end
  end

  def test_bun_lockfile_wins_over_package_json
    File.write(Rails.root.join("package.json"), "{}")
    FileUtils.touch(Rails.root.join("bun.lock"))

    assert_equal "bun", @setup.detect_package_manager
  end

  def test_detects_bun_as_the_bundler
    FileUtils.touch(Rails.root.join("bun.lock"))

    assert_equal "bun", @setup.detect_js_bundler
  end

  def test_mounts_the_engine_once
    routes = Rails.root.join("config/routes.rb")
    FileUtils.mkdir_p(routes.dirname)
    routes.write("Rails.application.routes.draw do\nend\n")
    @setup.define_singleton_method(:insert_into_file) do |file, text, after:, **|
      File.write(file, File.read(file).sub(after) { after + text })
    end
    2.times { @setup.copy_railsui_routes }

    assert_equal 1, routes.read.scan("mount Railsui::Engine").size
    assert_equal 1, routes.read.scan("root action:").size

    # A missing root still comes back
    routes.write(routes.read.sub(/^\s*root action:.*\n/, ""))
    @setup.copy_railsui_routes

    assert_equal 1, routes.read.scan("mount Railsui::Engine").size
    assert_equal 1, routes.read.scan("root action:").size
  ensure
    FileUtils.rm_f(routes)
  end

  def test_unreadable_agent_instructions_do_not_stop_an_update
    FileUtils.mkdir_p(Rails.root.join("AGENTS.md"))
    @setup.define_singleton_method(:say) { |text = "", *| puts text }
    output, = capture_io { @setup.write_agent_guide("hound", only_refresh: true) }

    assert_includes output, "Skipped the instructions"
  ensure
    FileUtils.rm_rf(Rails.root.join("AGENTS.md"))
  end

  def test_asks_for_a_flag_when_nobody_can_answer
    output, status = run_setup_check({}, input: "")

    assert_equal 1, status
    assert_includes output, "RAILSUI_SKIP_WARNINGS=1"
  end

  def test_continues_after_a_yes
    _, status = run_setup_check({}, input: "y\n")

    assert_nil status
  end

  def test_build_mode_works_next_to_an_importmap
    importmap = Rails.root.join("config/importmap.rb")
    FileUtils.mkdir_p(importmap.dirname)
    FileUtils.touch(importmap)
    FileUtils.touch(Rails.root.join("bun.lock"))
    output, status = run_setup_check({build: true}, input: "y\n")

    assert_nil status
    assert_includes output, "Both importmap.rb and JS bundler detected"
  ensure
    FileUtils.rm_f(importmap)
  end

  private

  # Returns what was printed, and the exit status if it stopped
  def run_setup_check(options, input:)
    status = nil
    @setup.define_singleton_method(:options) { options }
    @setup.define_singleton_method(:say) { |text = "", *| puts text }
    original = $stdin
    $stdin = StringIO.new(input)
    output, = capture_io do
      @setup.detect_and_warn_about_setup
    rescue SystemExit => e
      status = e.status
    end
    [output, status]
  ensure
    $stdin = original
  end
end
