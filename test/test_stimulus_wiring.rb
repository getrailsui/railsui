# frozen_string_literal: true

require "test_helper"

# A control that names a controller nobody registers does nothing and raises no error
class TestStimulusWiring < Minitest::Test
  ROOT = Railsui::Engine.root
  DOCS = ROOT.join("app/views/railsui")
  TEMPLATES = ROOT.join("lib/generators/railsui/install/templates/themes")
  PACKAGE = %w[
    clipboard combobox count-up date-range-picker dropdown modal password-toggle range read-more select-all tabs toast toggle tooltip
  ].map { |name| "railsui-#{name}" }
  INLINE = DOCS.join("shared/_inline_controllers.html.erb").read.scan(/register\("([\w-]+)"/).flatten
  # Controllers that the docs teach people to write themselves
  TUTORIALS = %w[alert dropdown]

  TEMPLATES.children.select(&:directory?).each do |path|
    theme = path.basename.to_s

    define_method(:"test_#{theme}_pages_use_existing_controllers") do
      assert_empty unknown_actions(path.join("views"), PACKAGE + theme_controllers(theme))
    end

    define_method(:"test_#{theme}_docs_use_existing_controllers") do
      assert_empty unknown_actions(DOCS.join("themes", theme), PACKAGE + INLINE + TUTORIALS + theme_controllers(theme))
    end
  end

  def test_shared_docs_use_existing_controllers
    assert_empty unknown_actions(DOCS.join("shared"), INLINE)
  end

  # Otherwise the line continues into the function call that registers the first controller
  def test_the_line_before_the_inline_controllers_ends_with_a_semicolon
    assert_match(/window\.StimulusUse \|\| \{\};$/, DOCS.join("shared/_cdn_dependencies.html.erb").read)
  end

  def test_docs_receive_the_theme_controllers_their_demos_use
    helpers = Class.new { include Railsui::ApplicationHelper }.new

    sources = helpers.theme_controller_sources(theme: "shepherd", page: %(<div data-controller="railsui-modal nav"></div>))

    assert_equal ["nav"], sources.keys
    assert_includes sources["nav"], "export default class"
    assert_empty helpers.theme_controller_sources(theme: nil, page: "")
    assert helpers.docs_importmap("shepherd").key?("stimulus-use")
  end

  private

  def theme_controllers(theme)
    TEMPLATES.join(theme, "javascript/controllers/railsui").glob("*_controller.js").map do |file|
      file.basename.to_s.delete_suffix("_controller.js").dasherize
    end
  end

  def unknown_actions(directory, known)
    directory.glob("**/*.erb").flat_map do |file|
      file.read.scan(/->([a-z][\w-]*)#\w+/).flatten.uniq.reject { |name| known.include?(name) }
        .map { |name| "#{file.relative_path_from(ROOT)}: #{name}" }
    end
  end
end
