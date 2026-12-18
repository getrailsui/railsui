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
end
