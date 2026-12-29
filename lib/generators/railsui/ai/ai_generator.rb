module Railsui
  module Generators
    class AiGenerator < Rails::Generators::Base
      desc "Adds Rails UI rules for Cursor, Claude Code and other coding agents, and an index in llms.txt"

      def write_files
        Railsui::AgentGuide.new.write_all.each { |file| say "✓ #{file}", :green }
        say ""
        say "Agents can now look up source with `bin/rails railsui:list` and `bin/rails railsui:show NAME`."
      rescue Railsui::AgentGuide::Error => e
        say e.message, :red
        exit(1)
      end
    end
  end
end
