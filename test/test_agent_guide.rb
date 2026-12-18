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

  def test_points_at_components_that_exist
    path = guide.content[%r{app/views/railsui/themes/\w+/components}]

    assert File.directory?(File.expand_path("../#{path}", __dir__))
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

  def read(file) = @root.join(file).read

  def install(kit)
    folder = @root.join("app/assets/stylesheets/railsui")
    FileUtils.rm_rf(folder)
    FileUtils.mkdir_p(folder.dirname)
    FileUtils.cp_r("#{KITS}/#{kit}/stylesheets/railsui", folder)
  end
end
