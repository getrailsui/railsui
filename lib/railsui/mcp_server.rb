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
      To copy a page or example into the app with the partials, images and controllers it needs,
      run railsui_plan_add, show the plan, then railsui_add. railsui_theme lists the kit's colors and classes.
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
      annotations(read_only_hint: true, destructive_hint: false, idempotent_hint: true, open_world_hint: false)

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
      annotations(read_only_hint: true, destructive_hint: false, idempotent_hint: true, open_world_hint: false)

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

    class Theme < MCP::Tool
      tool_name "railsui_theme"
      description "This app's Rails UI kit: its brand colors and theme tokens, and the component classes in its " \
                  "stylesheets (buttons, forms, cards, badges and more). Read it before styling new UI."
      input_schema(properties: {})
      annotations(read_only_hint: true, destructive_hint: false, idempotent_hint: true, open_world_hint: false)

      def self.call(server_context:)
        guide = AgentGuide.new(root: server_context[:root], theme: server_context[:library].theme)
        MCP::Tool::Response.new([{type: "text", text: guide.theme_summary}])
      rescue AgentGuide::Error => e
        MCP::Tool::Response.new([{type: "text", text: e.message}], error: true)
      end
    end

    ADD_SCHEMA = {
      properties: {
        name: {type: "string", description: "What to add, by its id from railsui_search: a page (pages/pricing), partial (shared/...), layout, example (components/modal/base) or Stimulus controller"},
        to: {type: "string", description: "Optional. A path in the app to copy a page or example to, such as app/views/marketing/pricing.html.erb. Without it, pages go where the installer puts them, and examples become partials in app/views/components."}
      },
      required: ["name"]
    }.freeze

    class PlanAdd < MCP::Tool
      tool_name "railsui_plan_add"
      description "What adding a Rails UI page, partial, layout, example or Stimulus controller to this app would do: " \
                  "every file it needs (partials, layout, images, controllers), which the app already has, and the route " \
                  "and config changes. Changes nothing. Run it before railsui_add."
      input_schema(ADD_SCHEMA)
      annotations(read_only_hint: true, destructive_hint: false, idempotent_hint: true, open_world_hint: false)

      def self.call(name:, server_context:, to: nil)
        installer = Installer.new(library: server_context[:library], root: server_context[:root])
        text = installer.plan(name, to: to).to_text(server_context[:root]).join("\n")
        MCP::Tool::Response.new([{type: "text", text: text}])
      rescue Installer::Error => e
        MCP::Tool::Response.new([{type: "text", text: e.message}], error: true)
      end
    end

    class Add < MCP::Tool
      tool_name "railsui_add"
      description "Add a Rails UI page, partial, layout, example or Stimulus controller to this app, with the files it " \
                  "needs. Skips files that are already the same. Stops without changing anything when a file in the app " \
                  "differs, unless overwrite is true. Run railsui_plan_add first and show the plan to the user."
      input_schema(
        properties: ADD_SCHEMA[:properties].merge(
          overwrite: {type: "boolean", description: "Replace files in the app that differ from Rails UI. Only when the user agreed."}
        ),
        required: ["name"]
      )
      annotations(read_only_hint: false, destructive_hint: true, idempotent_hint: true, open_world_hint: false)

      def self.call(name:, server_context:, to: nil, overwrite: false)
        installer = Installer.new(library: server_context[:library], root: server_context[:root])
        plan = installer.apply(installer.plan(name, to: to), overwrite: overwrite)
        text = ["Done.", *plan.to_text(server_context[:root]).drop(1)].join("\n")
        MCP::Tool::Response.new([{type: "text", text: text}])
      rescue Installer::Error => e
        MCP::Tool::Response.new([{type: "text", text: e.message}], error: true)
      end
    end

    class Rules < MCP::Resource
      uri "railsui://rules"
      resource_name "rules"
      title "Rails UI rules for this app"
      description "How to write UI in this app with its Rails UI kit"
      mime_type "text/markdown"

      def self.contents(server_context: nil)
        guide = AgentGuide.new(root: server_context[:root], theme: server_context[:library].theme)
        [MCP::Resource::TextContents.new(text: guide.rules, uri: uri_value, mime_type: mime_type_value)]
      end
    end

    class BuildScreen < MCP::Prompt
      prompt_name "build_screen"
      title "Build a screen with Rails UI"
      description "Steps to build a new screen, form or modal from this app's Rails UI kit"
      arguments [MCP::Prompt::Argument.new(name: "request", description: "What to build, such as \"a projects index\"", required: true)]

      def self.template(args, server_context: nil)
        guide = AgentGuide.new(root: server_context[:root], theme: server_context[:library].theme)
        text = "#{guide.skill}\n\nBuild this: #{args[:request] || args["request"]}"
        MCP::Prompt::Result.new(messages: [MCP::Prompt::Message.new(role: "user", content: MCP::Content::Text.new(text))])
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
        tools: [Search, Show, Theme, PlanAdd, Add],
        resources: [Rules],
        prompts: [BuildScreen],
        server_context: {library: library, root: Rails.root}
      )
    end

    def run(library)
      MCP::Server::Transports::StdioTransport.new(build(library)).open
    end
  end
end
