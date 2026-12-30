# frozen_string_literal: true

require "test_helper"
require "nokogiri"
require "rails/generators"
require "generators/railsui/emails/emails_generator"

TEMPLATES = File.expand_path("../lib/generators/railsui/emails/templates", __dir__)

class ApplicationMailer < ActionMailer::Base
  default from: "hello@example.com"
end

# The mailer and previews exactly as the generator copies them into an app
load File.join(TEMPLATES, "railsui_mailer.rb")
load File.join(TEMPLATES, "railsui_mailer_preview.rb")
RailsuiMailer.prepend_view_path(File.join(TEMPLATES, "views"))

class TestEmail < Minitest::Test
  EMAILS = RailsuiMailerPreview.public_instance_methods(false).sort
  GMAIL_CLIP_BYTES = 102 * 1024

  def teardown
    FileUtils.rm_f(Rails.root.join(Railsui::EmailTheme::PATH))
    Railsui::EmailTheme.reset!
  end

  def test_there_is_a_preview_for_every_email
    assert_equal RailsuiMailer.action_methods.sort.map(&:to_sym), EMAILS
    assert_operator EMAILS.size, :>=, 20
  end

  EMAILS.each do |name|
    define_method(:"test_#{name}_renders_html_and_text") do
      mail = RailsuiMailerPreview.new.public_send(name)
      html = mail.html_part.body.decoded
      text = mail.text_part.body.decoded
      doc = Nokogiri::HTML(html)

      assert mail.subject.present?, "subject"
      assert_operator html.bytesize, :<, GMAIL_CLIP_BYTES, "Gmail clips emails over 102 KB"

      preheader = doc.at_css("div[style*='display:none'][style*='mso-hide:all']")
      assert preheader&.text&.strip.present?, "preheader"

      doc.css("table").each do |table|
        assert_equal "presentation", table["role"], "layout tables are hidden from screen readers: #{table.to_s[0, 120]}"
      end
      doc.css("img").each { |img| assert img["alt"], "every image has alt text" }
      doc.css("a").each { |a| assert a["href"].present?, "every link goes somewhere: #{a}" }

      refute_match(/translation missing|#\{|\bnil\b/, html)
      refute_match(/<[a-z][^>]*>/i, text, "plain text part has no HTML")
      refute_match(/\n{4,}/, text, "plain text part has no big gaps")
      assert_includes html, "prefers-color-scheme: dark"
      assert_includes html, "<!--[if mso]>"
    end
  end

  def test_buttons_work_in_outlook_and_dark_mode
    html = RailsuiMailerPreview.new.password_reset.html_part.body.decoded
    button = Nokogiri::HTML(html).at_css("a.rui-email-button")

    assert_equal "Choose a new password", button.text.strip
    assert_includes button["style"], "mso-padding-alt:0"
    assert_includes button.parent["bgcolor"], "#"
    assert_match(/\.rui-email-button \{[^}]*background-color/, html)
  end

  def test_theme_comes_from_the_apps_email_yml
    FileUtils.mkdir_p(Rails.root.join("config/railsui"))
    File.write(Rails.root.join(Railsui::EmailTheme::PATH), <<~YAML)
      button_radius: 999
      light:
        primary: "#e11d48"
      company:
        name: Northwind
        address: 100 Main St, Portland, OR
    YAML
    Railsui::EmailTheme.reset!

    html = RailsuiMailerPreview.new.welcome.html_part.body.decoded

    assert_includes html, "background-color:#e11d48"
    assert_includes html, "border-radius:999px"
    assert_includes html, "Welcome to Northwind"
    assert_includes html, "100 Main St, Portland, OR"
    # Keys the file leaves out keep their defaults
    assert_includes html, Railsui::EmailTheme::DEFAULTS[:light][:card]
  end

  def test_a_broken_email_yml_falls_back_to_the_defaults
    FileUtils.mkdir_p(Rails.root.join("config/railsui"))
    File.write(Rails.root.join(Railsui::EmailTheme::PATH), "light: [unclosed")
    Railsui::EmailTheme.reset!

    assert_equal Railsui::EmailTheme::DEFAULTS[:light][:primary], Railsui::EmailTheme.current.light(:primary)
  end

  def test_logo_falls_back_to_the_name_without_an_absolute_url
    html = RailsuiMailerPreview.new.welcome.html_part.body.decoded

    assert_includes Nokogiri::HTML(html).at_css(".rui-email-logo-text").text, Railsui.config.application_name
  end

  def test_sign_in_code_stays_one_copyable_string
    doc = Nokogiri::HTML(RailsuiMailerPreview.new.sign_in_code.html_part.body.decoded)
    box = doc.at_css("td.rui-email-code")

    assert_equal "482 913", box.at_css(".rui-email-code-digits").text
    assert_includes box.text, "Expires in 10 minutes"
  end

  def test_addresses_in_details_keep_the_value_style
    doc = Nokogiri::HTML(RailsuiMailerPreview.new.email_changed.html_part.body.decoded)
    link = doc.at_css("td.rui-email-row a[href^='mailto:']")

    assert link, "addresses are linked by us, not by the email app"
    assert_includes link["style"], "text-decoration:none"
    assert_includes link["style"], "color:#{Railsui::EmailTheme::DEFAULTS[:light][:heading]}"
  end

  def write_style(style)
    FileUtils.mkdir_p(Rails.root.join("config/railsui"))
    File.write(Rails.root.join(Railsui::EmailTheme::PATH), "style: #{style}\n")
    Railsui::EmailTheme.reset!
    Nokogiri::HTML(RailsuiMailerPreview.new.receipt.html_part.body.decoded)
  end

  def test_card_style_is_the_default
    doc = Nokogiri::HTML(RailsuiMailerPreview.new.receipt.html_part.body.decoded)

    assert doc.at_css("table.rui-email-card-table")
    assert_nil doc.at_css(".rui-email-banner")
    assert doc.at_css(".rui-email-logo-text")
  end

  def test_flush_style_drops_the_card
    doc = write_style("flush")
    defaults = Railsui::EmailTheme::DEFAULTS[:light]

    assert_nil doc.at_css("table.rui-email-card-table")
    assert_includes doc.at_css("body")["style"], "background-color:#{defaults[:card]}"
    assert doc.at_css(".rui-email-footer-rule")
    assert_equal 600 - 16, Railsui::EmailTheme.current.content_width
  end

  def test_banner_style_puts_the_logo_on_the_primary_colour
    doc = write_style("banner")
    banner = doc.at_css("td.rui-email-banner")

    assert_equal Railsui::EmailTheme::DEFAULTS[:light][:primary], banner["bgcolor"]
    assert banner.at_css(".rui-email-logo-banner")
    assert_nil doc.at_css(".rui-email-logo-text"), "the logo only appears once"
    assert_match(/\.rui-email-banner \{ background-color: #{Railsui::EmailTheme::DEFAULTS[:dark][:primary]}/, doc.to_html)
  end

  def test_an_unknown_style_falls_back_to_card
    write_style("glossy")

    assert_equal "card", Railsui::EmailTheme.current.style
  end

  def test_every_email_renders_in_every_style
    Railsui::EmailTheme::STYLES.each do |style|
      write_style(style)
      EMAILS.each do |name|
        html = RailsuiMailerPreview.new.public_send(name).html_part.body.decoded
        assert_operator html.bytesize, :<, GMAIL_CLIP_BYTES, "#{name} in #{style}"
      end
    end
  end

  def test_each_theme_ships_valid_email_settings
    Dir[File.join(TEMPLATES, "themes/*.yml")].each do |file|
      data = YAML.safe_load_file(file).deep_symbolize_keys
      theme = Railsui::EmailTheme.new(data)

      %i[light dark].each do |scheme|
        %i[background card heading text muted primary primary_text].each do |key|
          assert_match(/\A#\h{6}\z/, theme.public_send(scheme, key), "#{File.basename(file)} #{scheme}.#{key}")
        end
      end
    end
    # Text on buttons and the banner must meet WCAG AA (4.5:1) in both modes
    lum = ->(hex) {
      hex.scan(/\h\h/).map { |c| c.to_i(16) / 255.0 }.map { |v| v <= 0.03928 ? v / 12.92 : ((v + 0.055) / 1.055)**2.4 }
        .zip([0.2126, 0.7152, 0.0722]).sum { |v, w| v * w }
    }
    Dir[File.join(TEMPLATES, "themes/*.yml")].each do |file|
      theme = Railsui::EmailTheme.new(YAML.safe_load_file(file).deep_symbolize_keys)
      %i[light dark].each do |scheme|
        a, b = [lum.(theme.public_send(scheme, :primary)), lum.(theme.public_send(scheme, :primary_text))].sort.reverse
        assert_operator (a + 0.05) / (b + 0.05), :>=, 4.5, "#{File.basename(file)} #{scheme} primary"
      end
    end
    assert_equal %w[corgie hound shepherd], Dir[File.join(TEMPLATES, "themes/*.yml")].map { |f| File.basename(f, ".yml") }.sort
  end
end

class TestEmailsGenerator < Minitest::Test
  def setup
    @root = Dir.mktmpdir("railsui-emails")
  end

  def teardown
    FileUtils.rm_rf(@root)
  end

  def run_generator(*args)
    capture_io { Railsui::Generators::EmailsGenerator.start(args, destination_root: @root) }
  end

  def test_adds_settings_mailer_views_and_previews
    run_generator "--theme=shepherd"

    assert_includes File.read(File.join(@root, "config/railsui/email.yml")), "#e11d48"
    assert File.exist?(File.join(@root, "app/mailers/railsui_mailer.rb"))
    assert File.exist?(File.join(@root, "app/views/railsui_mailer/password_reset.html.erb"))
    assert File.exist?(File.join(@root, "app/views/railsui_mailer/password_reset.text.erb"))
    assert File.exist?(File.join(@root, "test/mailers/previews/railsui_mailer_preview.rb"))
    refute File.exist?(File.join(@root, "app/views/devise"))
  end

  def write_app_file(path, content)
    full = File.join(@root, path)
    FileUtils.mkdir_p(File.dirname(full))
    File.write(full, content)
    full
  end

  def test_adds_a_test_that_renders_every_email
    FileUtils.mkdir_p(File.join(@root, "test"))
    run_generator

    assert_includes File.read(File.join(@root, "test/mailers/railsui_mailer_test.rb")), 'ActionMailer::Preview.find("railsui_mailer")'
  end

  def test_replaces_the_old_generated_mailer_test
    old = write_app_file("test/mailers/railsui_mailer_test.rb", "test \"promotion\" do\nend\ntest \"transactional\" do\nend\n")
    run_generator

    assert_includes File.read(old), "preview.emails.each"
  end

  def test_keeps_a_mailer_test_the_app_wrote
    mine = write_app_file("test/mailers/railsui_mailer_test.rb", "# my own test\n")
    run_generator

    assert_equal "# my own test\n", File.read(mine)
  end

  def test_replaces_the_old_generated_mailer_spec
    old = write_app_file("spec/mailers/railsui_mailer_spec.rb", "it \"promotion\"\nit \"transactional\"\n")
    run_generator

    assert_includes File.read(old), "RSpec.describe RailsuiMailer"
  end

  def test_keeps_an_existing_email_yml
    path = File.join(@root, "config/railsui/email.yml")
    FileUtils.mkdir_p(File.dirname(path))
    File.write(path, "radius: 4\n")

    run_generator "--theme=hound"

    assert_equal "radius: 4\n", File.read(path)
  end

  def test_themes_devise_when_the_app_uses_it
    File.write(File.join(@root, "Gemfile.lock"), "GEM\n  specs:\n    devise (4.9.4)\n")

    run_generator

    assert File.exist?(File.join(@root, "app/views/devise/mailer/reset_password_instructions.html.erb"))
    assert_includes File.read(File.join(@root, "config/initializers/railsui_email.rb")), 'Devise::Mailer.layout "railsui/email"'
  end

  def test_themes_the_rails_authentication_reset_email
    FileUtils.mkdir_p(File.join(@root, "app/mailers"))
    FileUtils.mkdir_p(File.join(@root, "app/views/passwords_mailer"))
    File.write(File.join(@root, "app/mailers/passwords_mailer.rb"), "class PasswordsMailer < ApplicationMailer\n  def reset(user)\n  end\nend\n")
    File.write(File.join(@root, "app/views/passwords_mailer/reset.html.erb"), "<p>You can reset your password on <%= link_to 'this page', '#' %>.</p>")

    run_generator

    assert_includes File.read(File.join(@root, "app/mailers/passwords_mailer.rb")), 'layout "railsui/email"'
    assert_includes File.read(File.join(@root, "app/views/passwords_mailer/reset.html.erb")), "email_button"
  end

  def test_leaves_a_customised_rails_authentication_email_alone
    FileUtils.mkdir_p(File.join(@root, "app/mailers"))
    FileUtils.mkdir_p(File.join(@root, "app/views/passwords_mailer"))
    File.write(File.join(@root, "app/mailers/passwords_mailer.rb"), "class PasswordsMailer < ApplicationMailer\nend\n")
    File.write(File.join(@root, "app/views/passwords_mailer/reset.html.erb"), "<p>Our own words</p>")

    run_generator

    assert_equal "<p>Our own words</p>", File.read(File.join(@root, "app/views/passwords_mailer/reset.html.erb"))
  end
end

class TestEmailDocs < Minitest::Test
def test_every_component_on_the_docs_page_renders
  Railsui::EmailDocsMailer::COMPONENTS.reject { |c| c[:code_only] }.each do |c|
    html = Railsui::EmailDocsMailer.snippet(c[:preview] || c[:code]).body.decoded
    assert_includes html, "<table", "#{c[:id]} drew nothing"
  end
end

def test_the_docs_page_covers_the_helpers
  code = Railsui::EmailDocsMailer::COMPONENTS.map { |c| c[:code] }.join
  %w[email_heading email_text email_link email_button email_fallback_link email_callout email_code email_details
     email_line_items email_columns email_stat email_progress email_list email_quote email_image email_divider
     email_spacer email_preheader email_footer].each do |helper|
    assert_includes code, helper
  end
end
end
