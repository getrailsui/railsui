require_dependency "railsui/application_controller"

module Railsui
  class ConfigurationsController < ApplicationController
    def create
      config_params = configuration_params.to_h

      # Runs the update generator, which installs the gems and builds the CSS
      Railsui::Configuration.update(config_params)

      sleep 1
      Railsui.restart

      build_mode_msg = config_params[:build_mode] ? " (#{config_params[:build_mode]} mode)" : ""
      redirect_to root_path(update: true), notice: "✅ App configuration updated successfully#{build_mode_msg}"
    rescue ArgumentError => e
      redirect_to root_path, alert: e.message
    end

    private

    def configuration_params
      params.require(:configuration)
        .permit(
          :application_name,
          :support_email,
          :theme,
          :body_classes,
          :build_mode,
          pages: []
        )
    end
  end
end
