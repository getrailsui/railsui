# frozen_string_literal: true

require "rails/command"

module Rails
  module Command
    # Rails finds this file by its path. It loads the app but doesn't initialize
    # it, so that it is quick and works without a database.
    class RailsuiCommand < Base
      desc "list [TYPE or TEXT]", "List what Rails UI has for this app"
      def list(text = nil, *more)
        with_library do |library|
          if text.nil?
            Railsui::LibraryText.overview(library)
              .push("", "List one: bin/rails railsui:list components", "Search:   bin/rails railsui:list modal")
          else
            type = library.class::TYPES.key?(text)
            entries = type ? library.entries(text) : library.search([text, *more].join(" "))
            entries &= library.search(more.join(" ")) if type && more.any?
            entries.empty? ? fail_with("Nothing found for #{[text, *more].join(" ").inspect}.") : lines(entries)
          end
        end
      end

      desc "show NAME", "Print the source of a component, page, controller, helper, icon, token or class"
      option :format, desc: "Print one format of an example: html, erb, js, css, ruby or bash"
      def show(name)
        with_library do |library|
          result = library.find(name)

          if result.entry
            source(library, result.entry)
          elsif result.matches.any?
            ["#{result.matches.size} matches. Show one of these:", *lines(result.matches)]
          else
            hint = result.suggestions.any? ? ["Similar names:", *lines(result.suggestions)] : ["See bin/rails railsui:list."]
            fail_with("Nothing is called #{name.inspect}.", *hint)
          end
        end
      end

      desc "mcp", "Run an MCP server over stdio, so coding agents can search and read Rails UI"
      def mcp
        require_application!
        theme = Railsui::Configuration.load!.theme
        fail_with("Rails UI is not installed in this app yet. Run `rails railsui:install` first.") if theme.blank?

        Railsui::McpServer.run(Railsui::Library.new(theme: theme))
      rescue LoadError => e
        fail_with(e.message)
      end

      private

      def with_library
        require_application!
        theme = Railsui::Configuration.load!.theme
        fail_with("Rails UI is not installed in this app yet. Run `rails railsui:install` first.") if theme.blank?

        $stdout.puts yield(Railsui::Library.new(theme: theme))
      rescue Errno::EPIPE
        # The output went to something like `head`, which has read enough
        exit(0)
      end

      def lines(entries) = Railsui::LibraryText.lines(entries)

      def source(library, entry)
        Railsui::LibraryText.source(library, entry, format: options[:format])
      rescue Railsui::LibraryText::MissingFormat => e
        fail_with(e.message)
      end

      def fail_with(*text)
        warn(*text)
        exit(1)
      end
    end
  end
end
