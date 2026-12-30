module Railsui
  module Generators
    # Adds Rails UI's email system to an app:
    #
    #   config/railsui/email.yml           colours, fonts, logo and footer, from the theme
    #   app/mailers/railsui_mailer.rb      23 ready-made emails
    #   app/views/railsui_mailer/          their HTML and plain-text views
    #   <previews>/railsui_mailer_preview.rb
    #   test/mailers/railsui_mailer_test.rb  renders every email
    #
    # and, when the app has them, themed views for Devise's emails and for the
    # password reset email from `rails generate authentication`.
    #
    #   bin/rails generate railsui:emails
    class EmailsGenerator < Rails::Generators::Base
      source_root File.expand_path("templates", __dir__)

      class_option :theme, type: :string, desc: "Theme to take colours from (defaults to the one in config/railsui.yml)"
      class_option :skip_devise, type: :boolean, default: false, desc: "Leave Devise's email views alone"

      def settings
        path = "config/railsui/email.yml"
        if File.exist?(File.join(destination_root, path)) && !options[:force]
          say_status :exist, "#{path} (kept: it may have your changes)", :blue
          return
        end

        source = "themes/#{theme}.yml"
        source = "themes/hound.yml" unless File.exist?(File.join(self.class.source_root, source))
        copy_file source, path, force: options[:force]
      end

      def mailer
        copy_file "railsui_mailer.rb", "app/mailers/railsui_mailer.rb"
        directory "views/railsui_mailer", "app/views/railsui_mailer"
      end

      def preview
        dir = File.directory?(File.join(destination_root, "spec")) && !File.directory?(File.join(destination_root, "test/mailers")) ? "spec" : "test"
        copy_file "railsui_mailer_preview.rb", "#{dir}/mailers/previews/railsui_mailer_preview.rb"
      end

      # A test that renders every email. It also replaces the test that
      # `rails generate mailer` made for the old sample emails, which would fail
      # once they're gone. A test the app has changed is left alone.
      def tests
        spec = File.join(destination_root, "spec/mailers/railsui_mailer_spec.rb")
        minitest = File.join(destination_root, "test/mailers/railsui_mailer_test.rb")

        if File.exist?(spec)
          copy_file "railsui_mailer_spec.rb", "spec/mailers/railsui_mailer_spec.rb", force: true if old_sample_test?(spec)
        elsif File.exist?(minitest)
          copy_file "railsui_mailer_test.rb", "test/mailers/railsui_mailer_test.rb", force: true if old_sample_test?(minitest)
        elsif File.directory?(File.join(destination_root, "test"))
          copy_file "railsui_mailer_test.rb", "test/mailers/railsui_mailer_test.rb"
        end
      end

      def devise
        return if options[:skip_devise] || !gem_in_bundle?("devise")

        directory "views/devise/mailer", "app/views/devise/mailer"
        create_file "config/initializers/railsui_email.rb", <<~RUBY
          # Devise's emails use Rails UI's email layout, like the rest of the app's email.
          Rails.application.config.to_prepare do
            Devise::Mailer.layout "railsui/email"
          end
        RUBY
      end

      # The mailer `rails generate authentication` adds, from Rails 8
      def rails_authentication
        mailer = File.join(destination_root, "app/mailers/passwords_mailer.rb")
        return unless File.exist?(mailer)

        view = File.join(destination_root, "app/views/passwords_mailer/reset.html.erb")
        # Only replace the stock view, never one the app has changed
        if !File.exist?(view) || File.read(view).include?("You can reset your password")
          copy_file "views/passwords_mailer/reset.html.erb", "app/views/passwords_mailer/reset.html.erb", force: true
          copy_file "views/passwords_mailer/reset.text.erb", "app/views/passwords_mailer/reset.text.erb", force: true
        end

        unless File.read(mailer).include?("railsui/email")
          inject_into_class "app/mailers/passwords_mailer.rb", "PasswordsMailer", "  layout \"railsui/email\"\n\n"
        end
      end

      def done
        say ""
        say "Rails UI emails are ready.", :green
        say "  Preview them:  /rails/mailers/railsui_mailer"
        say "  Restyle them:  config/railsui/email.yml"
        say "  Send one:      RailsuiMailer.with(to: user.email, name: user.name, url: ...).password_reset.deliver_later"
        say "  Image and logo URLs need config.action_mailer.asset_host (or absolute URLs) to show in inboxes."
      end

      private

      def theme
        options[:theme].presence || Railsui.config.theme.presence || "hound"
      end

      def old_sample_test?(path)
        content = File.read(path)
        content.include?("promotion") && content.include?("transactional")
      end

      def gem_in_bundle?(name)
        lockfile = File.join(destination_root, "Gemfile.lock")
        File.exist?(lockfile) && File.read(lockfile).match?(/^    #{Regexp.escape(name)} \(/)
      end
    end
  end
end
