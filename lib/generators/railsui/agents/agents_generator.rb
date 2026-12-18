module Railsui
  module Generators
    class AgentsGenerator < Rails::Generators::Base
      desc "Adds instructions for coding agents to AGENTS.md and CLAUDE.md"

      def write_guide
        Railsui::AgentGuide.new.write
        say "✓ Added Rails UI instructions for coding agents to AGENTS.md", :green
      rescue Railsui::AgentGuide::Error => e
        say e.message, :red
        exit(1)
      end
    end
  end
end
