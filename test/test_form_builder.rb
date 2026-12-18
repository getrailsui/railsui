# frozen_string_literal: true

require "test_helper"

class TestFormBuilder < Minitest::Test
  class User
    include ActiveModel::Model

    attr_accessor :dark_mode
  end

  def setup
    view = ActionController::Base.new.view_context
    @form = Railsui::FormBuilder.new(:user, User.new(dark_mode: true), view, {})
  end

  def test_switch_field_is_wrapped_by_default
    html = fragment(@form.switch_field(:dark_mode, label: "Dark"))

    assert html.at_css("div.form-group > input.form-input-switch[type=checkbox][checked]")
    assert_equal "Dark", html.at_css("div.form-group > label").text
  end

  def test_switch_field_without_wrapper
    html = fragment(@form.switch_field(:dark_mode, wrapper: false))

    assert_nil html.at_css("div")
    assert html.at_css("input.form-input-switch")
    assert_nil html.at_css("input")["wrapper"]
  end

  def test_switch_field_passes_options_to_the_wrapper
    html = fragment(@form.switch_field(:dark_mode, wrapper: {class: "custom"}))

    assert html.at_css("div.custom > input.form-input-switch")
  end

  private

  def fragment(html)
    Nokogiri::HTML::DocumentFragment.parse(html)
  end
end
