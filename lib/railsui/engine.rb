# frozen_string_literal: true

module Railsui
  class Engine < ::Rails::Engine
    isolate_namespace Railsui

    config.before_initialize do
      Railsui.config = Railsui::Configuration.load!
    end

    initializer "railsui.theme_helper" do
      # Scope helper registration to ActionController::Base only. The shared
      # :action_controller hook also fires for ActionController::API, which does
      # not define `helper` (it lacks AbstractController::Helpers), so using it
      # here crashes any app that loads an API controller. These are view-layer
      # helpers and are irrelevant to API controllers regardless.
      ActiveSupport.on_load :action_controller_base do
        helper Railsui::ThemeHelper
        helper Railsui::MetaTagsHelper
      end
    end

    # Email building blocks, for every mailer: Devise's, the app's own and Rails UI's
    initializer "railsui.email_helper" do
      ActiveSupport.on_load :action_mailer do
        helper Railsui::EmailHelper
      end
    end

    initializer "railsui.setup" do |app|
      config.assets.precompile << "railsui_manifest.js" if Rails.env.development?
    end

    initializer "railsui.assets.precompile" do |app|
      # Add engine builds path
      app.config.assets.paths << root.join("builds").to_s

      # Add engine JavaScript path for propshaft to serve
      app.config.assets.paths << root.join("app/javascript").to_s

      # Precompile Rails UI assets
      app.config.assets.precompile << "railsui/application.css"
      app.config.assets.precompile << %w[*.svg]

      # Support for both importmap and JS bundling modes
      # Importmap: JavaScript loaded via importmap pins (no precompilation needed)
      # Build mode: JavaScript bundled via jsbundling-rails (handled by bundler)

      # Ensure propshaft compatibility (Rails 7+)
      if defined?(Propshaft)
        app.config.assets.excluded_paths << Rails.root.join("node_modules")
      end
    end
  end
end
