require_dependency "railsui/application_controller"

module Railsui
  module Systems
    class FormsController < ApplicationController
      include ThemePage

      pages = %w[input input_group select checkbox radio switch action_text validation scaffolding]

      pages.each do |page|
        define_method(page) do
        end
      end
    end
  end
end
