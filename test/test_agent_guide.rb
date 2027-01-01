# frozen_string_literal: true

require "test_helper"

class TestAgentGuide < Minitest::Test
  KITS = File.expand_path("../lib/generators/railsui/install/templates/themes", __dir__)

  def setup
    @root = Pathname(Dir.mktmpdir)
    install "hound"
  end

  def teardown = FileUtils.rm_rf(@root)

  def test_only_lists_classes_the_kit_has
    kits.each do |kit|
      install kit
      css = @root.glob("app/assets/stylesheets/railsui/*.css").map(&:read).join
      names = guide(kit).classes.values.flatten

      assert_includes names, "btn-primary"
      names.each { |name| assert_match(/(\.|@utility )#{name}(?![\w-])/, css, "#{kit} has no #{name}") }
    end
  end

  def test_only_mentions_colors_the_kit_has
    assert_includes guide.content, "Use `primary-*` and `secondary-*` colors"

    install "corgie"
    assert_includes guide("corgie").content, "no `primary-*` colors"
  end

  # Everything but utilities and the classes of other libraries
  def test_lists_the_component_classes_of_every_kit
    kits.each do |kit|
      install kit
      css = @root.glob("app/assets/stylesheets/railsui/*.css").map(&:read).join
      defined = css.scan(/(?:^|[\s,&])\.([a-z][a-z0-9-]*)(?=[^{};]*\{)/).flatten.uniq
      components = defined.grep(/\A(btn|form|card|badge|alert|progress|divider|chat|display)-|nav-link|\Ah[1-6]/)

      assert_empty components - guide(kit).classes.values.flatten, kit
    end
  end

  def test_field_helpers_in_the_content_exist
    helpers = guide.content.scan(/`(?:f\.)?(check_box|radio_button|switch_field|form_help|error_message)/).flatten

    assert_equal 5, helpers.uniq.size
    helpers.each { |helper| assert_includes Railsui::FormBuilder.public_instance_methods(false), helper.to_sym }
  end

  def test_every_kit_only_mentions_names_that_can_be_looked_up
    kits.each do |kit|
      install kit
      library = Railsui::Library.new(root: @root, theme: kit)
      text = [guide(kit).content, guide(kit).rules, guide(kit).skill, guide(kit).index].join("\n")
      names = text.scan(/railsui:show ([a-z][\w\/-]+)/).flatten.uniq

      refute_empty names
      names.each { |name| assert library.find(name).entry, "#{kit} has no #{name}" }
      text.scan(/railsui:list ([a-z_]+)/).flatten.uniq.each { |name| refute_empty library.search(name), name }
    end
  end

  def test_generated_text_has_no_em_dashes
    kits.each do |kit|
      install kit

      refute_match(/\u2014/, [guide(kit).content, guide(kit).rules, guide(kit).index].join, kit)
    end
  end

  def test_index_lists_what_the_kit_has
    index = guide.index

    assert_includes index, "- modal/: base, centered_dual_action, dismiss_icon, single_action, with_form"
    assert_includes index, "- dashboard: Admin dashboard"
    assert_includes index, "--color-primary-*: 50, 100"
    assert_includes index, "`icon(name, options = {})`"
    assert_includes index, "The `railsui_charts` gem adds them."
    assert_match(%r{^- railsui_mailer/: .*\bwelcome\b}, index)
    assert_includes index, "`rails g railsui:emails` adds them"
    assert_operator index.bytesize, :<, 12_000
  end

  def test_rules_and_skill_point_to_the_emails
    [guide.rules, guide.skill].each do |text|
      assert_includes text, "bin/rails railsui:list mailers"
      assert_includes text, "rails g railsui:emails"
    end
  end

  def test_write_all_writes_every_file_once
    files = nil
    2.times { files = guide.write_all }

    assert_equal %w[AGENTS.md .cursor/rules/railsui.mdc .claude/rules/railsui.md .claude/skills/railsui/SKILL.md llms.txt], files
    files.each { |file| assert_equal 1, read(file).scan(Railsui::AgentGuide::START).size, file }
    refute_path_exists @root.join("CLAUDE.md")
  end

  def test_rules_start_with_valid_frontmatter
    guide.write_all
    cursor = frontmatter(".cursor/rules/railsui.mdc")
    claude = frontmatter(".claude/rules/railsui.md")

    assert_equal false, cursor["alwaysApply"]
    assert_includes cursor["globs"].split(","), "app/views/**/*"
    assert_includes claude["paths"], "app/views/**/*"
  end

  def test_skill_starts_with_valid_frontmatter
    guide.write_all
    skill = frontmatter(".claude/skills/railsui/SKILL.md")

    assert_equal "railsui", skill["name"]
    assert_includes skill["description"], "settings page"
  end

  def test_skill_lists_the_pages_of_each_kit
    kits.each do |kit|
      install kit
      library = Railsui::Library.new(root: @root, theme: kit)
      skill = guide(kit).skill

      assert_includes skill, "(#{kit} app kit)"
      library.entries("pages").each { |entry| assert_includes skill, "- #{entry.name}", kit }
    end
    assert_includes guide("corgie").skill, "- chat_new: A new chat page"
  end

  def test_write_all_keeps_what_the_app_wrote
    guide.write_all
    rules = @root.join(".cursor/rules/railsui.mdc")
    rules.write("#{rules.read.sub("alwaysApply: false", "alwaysApply: true")}\nOurs.\n")
    @root.join("llms.txt").write("# My app\n")
    guide("shepherd").write_all

    assert_includes rules.read, "alwaysApply: true"
    assert rules.read.end_with?("\nOurs.\n")
    assert_includes rules.read, "(shepherd app kit)"
    assert read("llms.txt").start_with?("# My app\n")
  end

  def test_refresh_only_updates_files_that_are_there
    guide.refresh
    refute_path_exists @root.join("AGENTS.md")

    guide.write_all
    @root.join("AGENTS.md").delete
    guide("shepherd").refresh

    refute_path_exists @root.join("AGENTS.md")
    assert_includes read("llms.txt"), "the shepherd app kit"
    assert_includes read(".claude/rules/railsui.md"), "(shepherd app kit)"
    assert_includes read(".claude/skills/railsui/SKILL.md"), "- bookings: Bookings index"
  end

  def test_creates_both_files_once
    2.times { guide.write }

    assert_equal 1, read("AGENTS.md").scan("## UI: Rails UI").size
    assert_equal 1, read("CLAUDE.md").scan("@AGENTS.md").size
  end

  def test_keeps_what_the_app_wrote
    @root.join("AGENTS.md").write("# My app\n\nRun the tests.\n")
    @root.join("CLAUDE.md").write("Be brief.\n")
    guide.write
    @root.join("AGENTS.md").write("#{read("AGENTS.md")}\nAfter.\n")
    guide("shepherd").write

    assert read("AGENTS.md").start_with?("# My app\n\nRun the tests.\n")
    assert read("AGENTS.md").end_with?("\nAfter.\n")
    assert_includes read("AGENTS.md"), "(shepherd app kit)"
    refute_includes read("AGENTS.md"), "(hound app kit)"
    assert read("CLAUDE.md").start_with?("Be brief.\n")
  end

  def test_leaves_a_claude_file_that_already_reads_agents
    @root.join("CLAUDE.md").write("@AGENTS.md\n")
    guide.write
    assert_equal "@AGENTS.md\n", read("CLAUDE.md")

    @root.join("CLAUDE.md").delete
    @root.join("CLAUDE.md").make_symlink("AGENTS.md")
    guide.write
    assert_equal 1, read("AGENTS.md").scan(Railsui::AgentGuide::START).size
  end

  def test_writes_once_when_agents_links_to_claude
    @root.join("CLAUDE.md").write("Be brief.\n")
    @root.join("AGENTS.md").make_symlink("CLAUDE.md")
    2.times { guide.write }

    assert_includes read("CLAUDE.md"), "`btn-primary`"
    assert_equal 1, read("CLAUDE.md").scan(Railsui::AgentGuide::START).size
  end

  def test_imports_when_claude_links_to_another_file
    @root.join("ai.md").write("Be brief.\n")
    @root.join("CLAUDE.md").make_symlink("ai.md")
    guide.write

    assert_includes read("ai.md"), "@AGENTS.md"
  end

  def test_stops_when_a_marker_is_missing
    text = "#{Railsui::AgentGuide::START}\nold\n\n# My rules\n"
    @root.join("AGENTS.md").write(text)

    assert_raises(Railsui::AgentGuide::Error) { guide.write }
    assert_equal text, read("AGENTS.md")
  end

  def test_keeps_text_in_another_encoding
    @root.join("AGENTS.md").binwrite("caf\xE9\n".b)
    refute_predicate guide, :installed?
    2.times { guide.write }

    assert @root.join("AGENTS.md").binread.start_with?("caf\xE9\n".b)
    assert_predicate guide, :installed?
  end

  def test_stops_when_rails_ui_is_not_installed
    assert_raises(Railsui::AgentGuide::Error) { guide(nil).write }
    FileUtils.rm_rf(@root.join("app"))
    assert_raises(Railsui::AgentGuide::Error) { guide.write }
    refute_path_exists @root.join("AGENTS.md")
  end

  def test_adds_the_mcp_server_only_when_the_app_bundles_mcp
    refute_includes guide.write_all, ".mcp.json"
    refute_path_exists @root.join(".mcp.json")
    refute_includes read("AGENTS.md"), "railsui_search"

    @root.join("Gemfile.lock").write("GEM\n  specs:\n    mcp (1.15.0)\n")
    @root.join(".cursor").mkpath
    @root.join(".cursor/mcp.json").write(JSON.generate({"mcpServers" => {"other" => {"command" => "x"}}}))
    written = guide.write_all

    assert_includes written, ".mcp.json"
    assert_equal({"command" => "bin/rails", "args" => ["railsui:mcp"]}, JSON.parse(read(".mcp.json")).dig("mcpServers", "railsui"))
    cursor = JSON.parse(read(".cursor/mcp.json"))["mcpServers"]
    assert_equal %w[other railsui], cursor.keys.sort
    assert_includes read("AGENTS.md"), "railsui_plan_add"
    assert_includes read(".claude/rules/railsui.md"), "codex mcp add railsui"
  end

  def test_keeps_the_developers_own_railsui_server
    @root.join("Gemfile.lock").write("GEM\n  specs:\n    mcp (1.15.0)\n")
    mine = {"type" => "stdio", "command" => "bundle", "args" => %w[exec rails railsui:mcp], "env" => {"RAILS_ENV" => "development"}}
    @root.join(".mcp.json").write(JSON.generate({"mcpServers" => {"railsui" => mine}}))
    @root.join(".cursor").mkpath
    @root.join(".cursor/mcp.json").write(JSON.generate({"mcpServers" => []}))

    assert_empty guide.write_mcp_configs
    assert_equal mine, JSON.parse(read(".mcp.json")).dig("mcpServers", "railsui")
    assert_equal [], JSON.parse(read(".cursor/mcp.json"))["mcpServers"]
  end

  def test_leaves_an_mcp_config_it_cannot_read_alone
    @root.join("Gemfile.lock").write("GEM\n  specs:\n    mcp (1.15.0)\n")
    @root.join(".mcp.json").write("{ not json")

    refute_includes guide.write_all, ".mcp.json"
    assert_equal "{ not json", read(".mcp.json")
  end

  def test_theme_summary
    text = guide.theme_summary

    assert_includes text, "# Hound app kit"
    assert_includes text, "btn-primary"
  end

  def test_installed
    refute_predicate guide, :installed?
    @root.join("AGENTS.md").write("# My app\n")
    refute_predicate guide, :installed?
    guide.write
    assert_predicate guide, :installed?
  end

  private

  def kits = Dir.children(KITS).select { |kit| File.directory?("#{KITS}/#{kit}/stylesheets") }

  def guide(theme = "hound") = Railsui::AgentGuide.new(root: @root, theme: theme)

  def frontmatter(file) = YAML.safe_load(read(file)[/\A---\n(.*?)^---$/m, 1])

  def read(file) = @root.join(file).read

  def install(kit)
    folder = @root.join("app/assets/stylesheets/railsui")
    FileUtils.rm_rf(folder)
    FileUtils.mkdir_p(folder.dirname)
    FileUtils.cp_r("#{KITS}/#{kit}/stylesheets/railsui", folder)
  end
end
