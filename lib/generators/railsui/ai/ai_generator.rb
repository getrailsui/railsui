module Railsui
  module Generators
    class AiGenerator < Rails::Generators::Base
      desc "Adds Rails UI rules for Cursor, Claude Code and other coding agents, and an index in llms.txt"

      def write_files
        guide = Railsui::AgentGuide.new
        guide.write_all.each { |file| say "✓ #{file}", :green }
        say ""
        if guide.mcp?
          say "Claude Code and Cursor will offer the Rails UI MCP server the next time they open this app."
          say "In Codex: codex mcp add railsui -- bin/rails railsui:mcp"
        else
          say "Agents can look up source with `bin/rails railsui:list` and `bin/rails railsui:show NAME`."
          say "To give them the Rails UI MCP server too, run `bundle add mcp --group development` and this again."
        end
      rescue Railsui::AgentGuide::Error => e
        say e.message, :red
        exit(1)
      end
    end
  end
end
