module Railsui
  # Themes do not all document the same components, forms and pages
  module ThemePage
    extend ActiveSupport::Concern

    included do
      before_action :ensure_theme_has_page
    end

    private

    def ensure_theme_has_page
      theme = Railsui.config.theme
      page = "#{controller_path.delete_prefix("railsui/systems/")}/#{action_name}"
      return if theme.present? && lookup_context.exists?("railsui/themes/#{theme}/#{page}", [], true)

      # Not redirect_to's alert option: the components controller has actions named flash and alert
      request.flash[:alert] = "The #{theme.to_s.humanize} theme has no #{action_name.humanize.downcase} page."
      redirect_to railsui.root_path
    end
  end
end
