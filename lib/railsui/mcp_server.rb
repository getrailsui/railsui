# frozen_string_literal: true

begin
  require "mcp"
rescue LoadError
  raise LoadError, "The Rails UI MCP server needs the mcp gem. Add it with `bundle add mcp --group development`, then try again."
end

module Railsui
  # An MCP server, over stdio, that lets coding agents search and read what Rails
  # UI has for this app: the same things as `railsui:list` and `railsui:show`.
  # It runs in the app, reads only the installed gems and the app's own files,
  # and never connects to anything.
  module McpServer
    INSTRUCTIONS = <<~TEXT
      Rails UI is installed in this Rails app. Before writing UI, search Rails UI for a page,
      component or form example that fits, read its source with railsui_show, and adapt it.
      Use the app kit's component classes and color tokens instead of raw Tailwind colors.
      Search with short words ("modal", "table", "dashboard"), or a type such as pages.
    TEXT

    class Search < MCP::Tool
      tool_name "railsui_search"
      description "Find Rails UI pages, component examples, Stimulus controllers, helpers, icons, color tokens and classes " \
                  "for this app's kit. With no query and no type, lists the types and how many of each there are."
      input_schema(
        properties: {
          query: {type: "string", description: "Words to search names and descriptions for, such as \"modal\" or \"pricing table\""},
          type: {type: "string", enum: Library::TYPES.keys, description: "Only this type of entry"}
        }
      )
      annotations(read_only_hint: true, idempotent_hint: true, open_world_hint: false)

      def self.call(server_context:, query: nil, type: nil)
        library = server_context[:library]
        query = query.to_s.strip

        text = if query.empty? && type.nil?
          [*LibraryText.overview(library), "", "Search with a query, or list one type."].join("\n")
        else
          entries = type ? library.entries(type) : library.search(query)
          entries &= library.search(query) if type && query.present?
          entries.empty? ? "Nothing found for #{[type, query].compact_blank.join(" ").inspect}." : LibraryText.lines(entries).join("\n")
        end

        MCP::Tool::Response.new([{type: "text", text: text}])
      end
    end

    class Show < MCP::Tool
      tool_name "railsui_show"
      description "The source of one Rails UI entry, by the id railsui_search returns (such as components/modal or " \
                  "pages/dashboard) or a short name (modal, btn-primary, f.text_field). Examples come in several formats."
      input_schema(
        properties: {
          name: {type: "string", description: "An id from railsui_search, or a short name"},
          format: {type: "string", enum: Library::FORMATS, description: "Only this format of an example"}
        },
        required: ["name"]
      )
      annotations(read_only_hint: true, idempotent_hint: true, open_world_hint: false)

      def self.call(name:, server_context:, format: nil)
        library = server_context[:library]
        result = library.find(name)

        text, error = if result.entry
          [LibraryText.source(library, result.entry, format: format).join("\n"), false]
        elsif result.matches.any?
          [["#{result.matches.size} entries match. Show one of these:", *LibraryText.lines(result.matches)].join("\n"), false]
        else
          hint = result.suggestions.any? ? ["Similar names:", *LibraryText.lines(result.suggestions)] : ["Use railsui_search to find names."]
          [["Nothing is called #{name.inspect}.", *hint].join("\n"), true]
        end

        MCP::Tool::Response.new([{type: "text", text: text}], error: error)
      rescue LibraryText::MissingFormat => e
        MCP::Tool::Response.new([{type: "text", text: e.message}], error: true)
      end
    end

    module_function

    def build(library)
      MCP::Server.new(
        name: "railsui",
        title: "Rails UI",
        version: Railsui::VERSION,
        website_url: "https://railsui.com/docs",
        instructions: INSTRUCTIONS + "This app uses the #{library.theme.titleize} app kit.",
        tools: [Search, Show],
        server_context: {library: library}
      )
    end

    def run(library)
      MCP::Server::Transports::StdioTransport.new(build(library)).open
    end
  end
end
