# frozen_string_literal: true

require "test_helper"
require "action_controller/test_case"

class TestThemePages < Minitest::Test
  DOCS = Railsui::Engine.root.join("app/views/railsui/themes")
  TEMPLATES = Railsui::Engine.root.join("lib/generators/railsui/install/templates/themes")

  def setup
    require_dependency "railsui/systems/components_controller"
    @theme = Railsui.config.theme
    Railsui.config.theme = "hound"
  end

  def teardown
    Railsui.config.theme = @theme
  end

  def test_a_page_the_theme_lacks_redirects_with_a_message
    request, response = guard("datalist")

    assert_equal 302, response.status
    assert_equal "The Hound theme has no datalist page.", request.flash[:alert]
  end

  def test_a_page_the_theme_has_is_shown
    _request, response = guard("card")

    refute_equal 302, response.status
  end

  # Demos render partials that are copied into the app, so the theme has to ship them
  def test_demos_only_render_partials_that_the_theme_ships
    missing = DOCS.glob("**/*.erb").flat_map do |file|
      theme = file.relative_path_from(DOCS).each_filename.first
      file.read.scan(/<%=\s*render[ (]["'](rui\/[\w\/]+)["']/).flatten.uniq
        .reject { |name| TEMPLATES.join(theme, "views", File.dirname(name), "_#{File.basename(name)}.html.erb").exist? }
        .map { |name| "#{file.relative_path_from(DOCS)}: #{name}" }
    end

    assert_empty missing
  end

  private

  # Runs the real controller, with only the route to the docs stubbed
  def guard(page)
    controller = Railsui::Systems::ComponentsController.new
    controller.define_singleton_method(:railsui) { Struct.new(:root_path).new("/railsui") }
    request = ActionController::TestRequest.create(controller.class)
    response = ActionDispatch::TestResponse.create
    controller.set_request!(request)
    controller.set_response!(response)
    controller.action_name = page
    controller.send(:ensure_theme_has_page)
    [request, response]
  end
end
