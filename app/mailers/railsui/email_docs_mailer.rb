module Railsui
  # Renders every email helper once, for the Mailers > Components docs page
  class EmailDocsMailer < ActionMailer::Base
    layout "railsui/email"
    helper Railsui::EmailHelper

    def components
      mail(to: "preview@example.com", from: "preview@example.com", subject: "Rails UI email components") do |format|
        format.html
      end
    end
  end
end
