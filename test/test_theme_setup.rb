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
    FileUtils.rm_f([*LOCKFILES.keys, "package.json", "app/views/layouts/application.html.erb", "app/assets/config/manifest.js"].map { |file| Rails.root.join(file) })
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
    replace_method(@setup, :insert_into_file) do |file, text, after:, **|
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

  def test_links_the_compiled_css_before_the_other_stylesheets
    [":app", '"application"'].each do |name|
      layout = in_app("app/views/layouts/application.html.erb", <<~ERB)
        <head>
            <%= stylesheet_link_tag #{name}, "data-turbo-track": "reload" %>
        </head>
      ERB
      2.times { quietly { @setup.link_tailwind_stylesheet } }

      assert_equal ['"tailwind"', name], layout.read.scan(/stylesheet_link_tag ([^,]+),/).flatten
    end
  end

  def test_links_the_compiled_css_in_a_layout_without_stylesheets
    layout = in_app("app/views/layouts/application.html.erb", "<head>\n  <title>App</title>\n</head>\n")
    quietly { @setup.link_tailwind_stylesheet }

    assert_match(/<title>.*stylesheet_link_tag "tailwind".*<\/head>/m, layout.read)
  end

  def test_declares_the_builds_for_sprockets_once
    manifest = in_app("app/assets/config/manifest.js", "//= link_tree ../images")
    2.times { quietly { @setup.declare_builds_for_sprockets } }

    assert_equal "//= link_tree ../images\n//= link_tree ../builds\n", manifest.read
  end

  def test_installs_the_gems_that_action_text_adds
    commands = []
    replace_method(@setup, :rails_command) { |command| commands << command }
    replace_method(@setup, :run) { |command| commands << "#{command} #{ENV["RUBYOPT"].to_s[/bundler.setup/]}".strip }
    replace_method(@setup, :action_text_installed?) { false }
    @setup.install_gems

    assert_equal ["action_text:install", "bundle install"], commands.last(2)
  end

  def test_installs_gems_outside_the_bundler_of_the_app
    rubyopt = ENV["RUBYOPT"]
    ENV["RUBYOPT"] = "-rbundler/setup"
    seen = nil
    replace_method(@setup, :run) { |_command| seen = ENV["RUBYOPT"].to_s }
    @setup.bundle_install

    refute_includes seen, "bundler/setup"
  ensure
    ENV["RUBYOPT"] = rubyopt
  end

  # A plain `run "bundle install"` fails on a gem the generator has just added
  def test_generators_install_gems_through_bundle_install
    Railsui::Engine.root.glob("lib/generators/railsui/**/*_generator.rb").each do |file|
      refute_match(/run\(? ?["']bundle install/, file.read, file.basename.to_s)
    end
  end

  def test_sets_a_mailer_host_for_tests_once
    config = in_app("config/environments/test.rb", "Rails.application.configure do\n  config.eager_load = false\nend\n")
    2.times { @setup.set_mailer_host_for_tests }

    assert_equal <<~RUBY, config.read
      Rails.application.configure do
        config.eager_load = false

        config.action_mailer.default_url_options = { host: "www.example.com" }
      end
    RUBY
  ensure
    FileUtils.rm_f(config) if config
  end

  def test_unreadable_agent_instructions_do_not_stop_an_update
    FileUtils.mkdir_p(Rails.root.join("AGENTS.md"))
    replace_method(@setup, :say) { |text = "", *| puts text }
    output, = capture_io { @setup.write_agent_guide("hound", only_refresh: true) }

    assert_includes output, "Skipped the instructions"
  ensure
    FileUtils.rm_rf(Rails.root.join("AGENTS.md"))
  end

  def test_adds_the_mcp_gem_for_development_once
    calls = record(:gem, :run)
    gemfile = in_app("Gemfile", "source \"https://rubygems.org\"\n")

    @setup.add_mcp_gem
    assert_equal [[:gem, ["mcp", "~> 1.9", {group: :development}]]], calls

    calls.clear
    gemfile.write("gem \"mcp\", group: :development\n")
    @setup.add_mcp_gem(bundle: true)
    assert_empty calls
  ensure
    FileUtils.rm_f(gemfile) if gemfile
  end

  def test_bundles_the_mcp_gem_when_asked
    calls = record(:gem, :run)
    gemfile = in_app("Gemfile", "source \"https://rubygems.org\"\n")

    @setup.add_mcp_gem(bundle: true)
    assert_equal [:gem, :run], calls.map(&:first)
  ensure
    FileUtils.rm_f(gemfile) if gemfile
  end

  def test_puts_the_gemfile_back_when_the_mcp_gem_will_not_install
    calls = record(:say)
    gemfile = in_app("Gemfile", "source \"https://rubygems.org\"\n")
    replace_method(@setup, :gem) { |*| gemfile.write(gemfile.read + "gem \"mcp\"\n") }
    replace_method(@setup, :run) { |*| false }

    @setup.add_mcp_gem(bundle: true)
    assert_equal "source \"https://rubygems.org\"\n", gemfile.read
    assert calls.any? { |_, (text)| text.include?("bundle add mcp") }
  ensure
    FileUtils.rm_f(gemfile) if gemfile
  end

  def test_sees_the_mcp_gem_written_with_parentheses
    calls = record(:gem, :run)
    gemfile = in_app("Gemfile", "gem(\"mcp\", group: :development)\n")

    @setup.add_mcp_gem(bundle: true)
    assert_empty calls
  ensure
    FileUtils.rm_f(gemfile) if gemfile
  end

  def test_writes_the_mcp_server_with_the_agent_instructions
    stylesheets = Rails.root.join("app/assets/stylesheets/railsui")
    FileUtils.mkdir_p(stylesheets.dirname)
    FileUtils.cp_r(Railsui::Engine.root.join("lib/generators/railsui/install/templates/themes/hound/stylesheets/railsui"), stylesheets)
    lockfile = in_app("Gemfile.lock", "GEM\n  specs:\n    mcp (1.15.0)\n")
    record(:say)

    @setup.write_agent_guide("hound")

    assert_equal ["railsui:mcp"], JSON.parse(Rails.root.join(".mcp.json").read).dig("mcpServers", "railsui", "args")
    assert Rails.root.join(".cursor/mcp.json").exist?
  ensure
    FileUtils.rm_rf([stylesheets, lockfile, *%w[AGENTS.md CLAUDE.md .mcp.json .cursor].map { |file| Rails.root.join(file) }].compact)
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

  # Replaces generator actions with a log of their calls
  def record(*names)
    calls = []
    names.each { |name| replace_method(@setup, name) { |*args, **options| calls << [name, options.empty? ? args : [*args, options]] } }
    calls
  end

  def in_app(file, text)
    path = Rails.root.join(file)
    path.dirname.mkpath
    path.write(text)
    path
  end

  def quietly
    replace_method(@setup, :say) { |*| }
    yield
  end

  # Returns what was printed, and the exit status if it stopped
  def run_setup_check(options, input:)
    status = nil
    replace_method(@setup, :options) { options }
    replace_method(@setup, :say) { |text = "", *| puts text }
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
