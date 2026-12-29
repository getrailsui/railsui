require "test_helper"

# Renders every Rails UI email from its preview, so a broken view fails a test
class RailsuiMailerTest < ActionMailer::TestCase
  preview = ActionMailer::Preview.find("railsui_mailer")

  preview.emails.each do |email|
    test "#{email} renders" do
      mail = preview.call(email)

      assert_predicate mail.html_part.body.decoded, :present?
      assert_predicate mail.text_part.body.decoded, :present?
    end
  end
end
