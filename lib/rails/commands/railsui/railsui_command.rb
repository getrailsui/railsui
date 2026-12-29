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
            library.class::TYPES.map { |type, label| "#{type} (#{library.entries(type).size}): #{label}" }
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

      def lines(entries)
        entries.map do |entry|
          note = entry.note.presence
          next entry.id unless note

          note.start_with?("(") ? "#{entry.id}#{note}" : "#{entry.id}: #{note}"
        end
      end

      def source(library, entry)
        return [entry.source, *examples_of(library, entry)] unless library.example?(entry)

        snippets = library.snippets(entry)
        if options[:format]
          formats = snippets.map(&:first).uniq
          snippets = snippets.select { |format, _, _| format == options[:format] }
          fail_with("#{entry.id} has no #{options[:format]}. It has: #{formats.join(", ")}.") if snippets.empty?
        end

        missing = library.missing_controllers(snippets)
        notes = missing.map { |name| "Note: this app has no #{name.inspect} Stimulus controller. Add one, or leave it out." }

        notes + snippets.flat_map do |format, heading, code|
          broken = format == "erb" && !library.valid_erb?(code)
          title = [entry.id, heading, format].compact.join(" | ")
          ["=== #{title} ===", *("Note: this ERB has a syntax error. Fix it, or use the HTML." if broken), code, ""]
        end
      end

      def examples_of(library, entry)
        return [] unless entry.type == "controllers"

        using = library.examples_using(entry.name)
        using.any? ? ["", "// Examples that use it: #{using.map(&:id).join(", ")}"] : []
      end

      def fail_with(*text)
        warn(*text)
        exit(1)
      end
    end
  end
end
