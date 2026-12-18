# frozen_string_literal: true

require "test_helper"

class TestEngine < Minitest::Test
  def test_api_controllers_can_be_loaded
    assert_kind_of Class, Class.new(ActionController::API)
  end

  def test_view_helpers_are_available_to_base_controllers
    helpers = ActionController::Base._helpers

    assert_includes helpers, Railsui::ThemeHelper
    assert_includes helpers, Railsui::MetaTagsHelper
  end

  def test_every_route_leads_to_an_action
    missing = Railsui::Engine.routes.routes.filter_map do |route|
      controller, action = route.defaults.values_at(:controller, :action)
      next if controller.nil? || action_exists?(controller, action)

      "#{controller}##{action}"
    end

    assert_empty missing
  end

  # Tailwind 4 has no opacity utilities, so these colors would show at full strength
  def test_docs_and_layouts_do_not_rely_on_tailwind_3
    views = Dir[Railsui::Engine.root.join("app/views/**/*.erb")]

    assert_empty views.select { |view| File.read(view).match?(/cdn\.tailwindcss\.com|@tailwindcss\/browser/) }
    assert_empty views.select { |view| File.read(view).match?(/(?<!:)\b(bg|ring)-[a-z]+(-\d+)? (bg|ring)-opacity-\d+/) }
  end

  def test_demo_avatars_stay_within_the_available_photos
    helpers = ActionController::Base.helpers

    assert_equal "https://randomuser.me/api/portraits/men/0.jpg", helpers.demo_avatar_url(id: "100")
    assert_equal "https://randomuser.me/api/portraits/women/99.jpg", helpers.demo_avatar_url(id: 99, variant: :women)
    assert_equal "https://randomuser.me/api/portraits/men/22.jpg", helpers.demo_avatar_url
  end

  def test_settings_that_fail_validation_give_a_message
    require_dependency "railsui/configurations_controller"
    controller = Railsui::ConfigurationsController.new
    redirect = nil
    controller.define_singleton_method(:configuration_params) { { support_email: "not-an-email" } }
    controller.define_singleton_method(:root_path) { |*| "/railsui" }
    controller.define_singleton_method(:redirect_to) { |path, **options| redirect = [path, options] }
    original = Railsui::Configuration.method(:update)
    Railsui::Configuration.define_singleton_method(:update) { |*| raise ArgumentError, "Invalid email" }

    controller.create

    assert_equal ["/railsui", { alert: "Invalid email" }], redirect
  ensure
    Railsui::Configuration.define_singleton_method(:update, original) if original
  end

  private

  def action_exists?(controller, action)
    klass = "#{controller.camelize}Controller".safe_constantize
    return false if klass.nil?

    klass.action_methods.include?(action) || Railsui::Engine.root.join("app/views/#{controller}/#{action}.html.erb").exist?
  end
end
