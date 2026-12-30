require "rails_helper"

# Renders every Rails UI email from its preview, so a broken view fails a spec
RSpec.describe RailsuiMailer, type: :mailer do
  preview = ActionMailer::Preview.find("railsui_mailer")

  preview.emails.each do |email|
    it "renders #{email}" do
      mail = preview.call(email)

      expect(mail.html_part.body.decoded).to be_present
      expect(mail.text_part.body.decoded).to be_present
    end
  end
end
