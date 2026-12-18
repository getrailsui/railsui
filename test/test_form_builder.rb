# frozen_string_literal: true

require "test_helper"

class TestFormBuilder < Minitest::Test
  class User
    include ActiveModel::Model

    attr_accessor :dark_mode, :role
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
    assert_nil html.at_css("input.form-input-switch")["wrapper"]
  end

  def test_switch_field_sends_a_value_when_it_is_off
    inputs = fragment(@form.switch_field(:dark_mode)).css("input[name='user[dark_mode]']")

    assert_equal [["hidden", "0"], ["checkbox", "1"]], inputs.map { |input| [input["type"], input["value"]] }
  end

  def test_switch_field_without_the_hidden_field
    html = fragment(@form.switch_field(:dark_mode, include_hidden: false))

    assert_empty html.css("input[type=hidden]")
  end

  def test_switch_field_passes_options_to_the_wrapper
    html = fragment(@form.switch_field(:dark_mode, wrapper: {class: "custom"}))

    assert html.at_css("div.custom > input.form-input-switch")
  end

  # AGENTS.md tells coding agents about these differences
  def test_which_fields_show_help_and_errors
    @form.object.errors.add(:dark_mode, "is wrong")

    assert_equal 1, @form.switch_field(:dark_mode).scan("is wrong").size
    refute_includes @form.check_box(:dark_mode, label: "Dark"), "is wrong"
    refute_includes @form.radio_button(:dark_mode, "1", label: "Dark"), "is wrong"
    assert_includes @form.text_field(:dark_mode, help: "Some help"), "Some help"
  end

  def test_select_takes_label_and_help_in_the_last_hash
    html = @form.select(:role, ["Admin"], {}, {label: "Team role", help: "Pick one"})

    assert_includes html, "Team role"
    assert_includes html, "Pick one"
  end

  private

  def fragment(html)
    Nokogiri::HTML::DocumentFragment.parse(html)
  end
end
