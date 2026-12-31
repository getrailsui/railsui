module Railsui
  module Generators
    # bin/rails g railsui:add pages/pricing
    # bin/rails g railsui:add components/modal/base --to app/views/projects/_new_modal.html.erb
    class AddGenerator < Rails::Generators::Base
      desc "Copies a Rails UI page, partial, layout, example or Stimulus controller into the app, " \
           "with the partials, images and controllers it needs"

      argument :item, type: :string, banner: "NAME", desc: "An id from bin/rails railsui:list, such as pages/pricing"
      class_option :to, type: :string, desc: "Copy a page or example to this path instead"
      class_option :overwrite, type: :boolean, default: false, desc: "Replace files in the app that differ from Rails UI"

      def add
        theme = Railsui::Configuration.load!.theme
        if theme.blank?
          say "Rails UI is not installed in this app yet. Run `rails railsui:install` first.", :red
          exit(1)
        end

        installer = Railsui::Installer.new(library: Railsui::Library.new(theme: theme))
        plan = installer.plan(item, to: options[:to])
        if options[:pretend]
          say plan.to_text(Rails.root).join("\n")
          return
        end

        installer.apply(plan, overwrite: options[:overwrite])
        say ["Added #{plan.entry.id}:", *plan.to_text(Rails.root).drop(1)].join("\n"), :green
      rescue Railsui::Installer::Error => e
        say e.message, :red
        exit(1)
      end
    end
  end
end
