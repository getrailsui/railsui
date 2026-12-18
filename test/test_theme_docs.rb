# frozen_string_literal: true

require "test_helper"

# Each theme has its own copy of the docs pages, so check the links and partials of all of them
class TestThemeDocs < Minitest::Test
  ROOT = Railsui::Engine.root
  DOCS = ROOT.join("app/views/railsui/themes")
  TEMPLATES = ROOT.join("lib/generators/railsui/install/templates/themes")
  THEMES = DOCS.children.select(&:directory?).map { |path| path.basename.to_s }.sort

  THEMES.each do |theme|
    define_method(:"test_#{theme}_index_pages_render") do
      assert_includes render_docs(theme, "components"), "/systems/components/accordion"
      assert_includes render_docs(theme, "content"), "/systems/content/typography"
    end

    define_method(:"test_#{theme}_docs_link_to_existing_component_pages") do
      missing = live_lines(theme).flat_map do |file, line|
        line.scan(/systems_components_([a-z_]+)_path/).flatten
          .reject { |name| DOCS.join(theme, "components/_#{name}.html.erb").exist? }
          .map { |name| "#{file}: #{name}" }
      end

      assert_empty missing
    end

    # The docs are rendered by the engine, where the routes of the app need the main_app proxy
    define_method(:"test_#{theme}_docs_link_to_app_pages_through_main_app") do
      links = live_lines(theme).select { |_, line| line.match?(/(?<!main_app\.)\brui_[a-z_]+_(path|url)\b/) }

      assert_empty links
    end
  end

  def test_theme_views_have_no_duplicate_keys
    views = Dir[DOCS.join("**/*.erb"), TEMPLATES.join("**/*.html.erb")]
    _, warnings = capture_io do
      views.each do |view|
        source = ActionView::Template::Handlers::ERB::Erubi.new(File.read(view)).src
        verbose, $VERBOSE = $VERBOSE, true
        begin
          RubyVM::InstructionSequence.compile("def view\n#{source}\nend", view)
        ensure
          $VERBOSE = verbose
        end
      end
    end

    assert_empty warnings.lines.grep(/duplicated/)
  end

  # Images have to go through the asset pipeline, the app has no copy of them in public/
  def test_theme_views_have_no_hardcoded_image_paths
    views = Dir[TEMPLATES.join("**/*.html.erb")].select { |view| File.read(view).match?(/<img[^>]+src="\/(?!\/)/) }

    assert_empty views
  end

  # Both are split into hundreds of files on the CDN unless they are bundled
  def test_corgie_pins_bundled_versions_of_packages_with_many_files
    pins = Class.new { include Railsui::ThemeSetup }.new.importmap_theme_dependencies("corgie")

    assert_match(/\?bundle\z/, pins["highlight.js"])
    assert_match(/\?bundle\z/, pins["sanitize-html"])
  end

  private

  def render_docs(theme, page)
    Railsui::ApplicationController.renderer.render(partial: "railsui/themes/#{theme}/#{page}", layout: false)
  end

  # Lines that run when the page renders, without the escaped code examples
  def live_lines(theme)
    Dir[DOCS.join(theme, "**/*.erb")].flat_map do |file|
      File.readlines(file).reject { |line| line.include?("<%%") }.map { |line| [file.delete_prefix("#{DOCS}/"), line] }
    end
  end
end
