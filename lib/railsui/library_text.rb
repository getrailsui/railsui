# frozen_string_literal: true

module Railsui
  # The text that `railsui:list`, `railsui:show` and the MCP server print for
  # entries of the Library, so that people and agents read the same thing.
  module LibraryText
    class MissingFormat < StandardError; end

    module_function

    def lines(entries)
      entries.map do |entry|
        note = entry.note.presence
        next entry.id unless note

        note.start_with?("(") ? "#{entry.id}#{note}" : "#{entry.id}: #{note}"
      end
    end

    def overview(library)
      library.class::TYPES.map { |type, label| "#{type} (#{library.entries(type).size}): #{label}" }
    end

    # Raises MissingFormat when the entry has no example in that format
    def source(library, entry, format: nil)
      return [entry.source, *examples_of(library, entry)] unless library.example?(entry)

      snippets = library.snippets(entry)
      if format
        formats = snippets.map(&:first).uniq
        snippets = snippets.select { |kind, _, _| kind == format }
        raise MissingFormat, "#{entry.id} has no #{format}. It has: #{formats.join(", ")}." if snippets.empty?
      end

      missing = library.missing_controllers(snippets)
      notes = missing.map { |name| "Note: this app has no #{name.inspect} Stimulus controller. Add one, or leave it out." }

      notes + snippets.flat_map do |kind, heading, code|
        broken = kind == "erb" && !library.valid_erb?(code)
        title = [entry.id, heading, kind].compact.join(" | ")
        ["=== #{title} ===", *("Note: this ERB has a syntax error. Fix it, or use the HTML." if broken), code, ""]
      end
    end

    def examples_of(library, entry)
      return [] unless entry.type == "controllers"

      using = library.examples_using(entry.name)
      using.any? ? ["", "// Examples that use it: #{using.map(&:id).join(", ")}"] : []
    end
  end
end
