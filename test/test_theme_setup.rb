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
end
