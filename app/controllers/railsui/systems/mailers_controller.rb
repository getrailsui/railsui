require_dependency "railsui/application_controller"

module Railsui
  module Systems
    class MailersController < ApplicationController
      TEMPLATES = {
        "Account" => %w[welcome confirm_email magic_link sign_in_code password_reset password_changed email_changed new_sign_in team_invite account_deleted],
        "Billing" => %w[receipt invoice payment_failed trial_ending subscription_renewal subscription_cancelled refund],
        "Notifications" => %w[mention digest export_ready usage_limit],
        "Marketing" => %w[announcement],
        "Starter" => %w[minimal]
      }.freeze

      def overview
      end

      # Each email as the app's own RailsuiMailer renders it, so the gallery
      # shows the app's email.yml and any edits made to the views
      def templates
        @templates = TEMPLATES
        @email = params[:email].presence_in(TEMPLATES.values.flatten) || "welcome"
        @phone = params[:width] == "phone"
        @part = params[:part] == "text" ? "text" : "html"

        preview = ActionMailer::Preview.find("railsui_mailer")
        if preview&.email_exists?(@email)
          @mail = preview.call(@email)
        else
          @missing = true
        end
      rescue StandardError => e
        @error = e
      end

      def components
        @components = Railsui::EmailDocsMailer::COMPONENTS.map do |c|
          c[:code_only] ? c : c.merge(html: String.new(Railsui::EmailDocsMailer.snippet(c[:preview] || c[:code]).body.decoded))
        end
      end

      %w[devise layout minimal promotion transactional].each do |page|
        define_method(page) do
          redirect_to systems_mailers_templates_path(email: (page == "minimal" ? "minimal" : nil)), status: :moved_permanently
        end
      end
    end
  end
end
