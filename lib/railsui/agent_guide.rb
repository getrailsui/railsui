# frozen_string_literal: true

module Railsui
  # Writes instructions for coding agents to the app's AGENTS.md, so that the UI
  # they write uses the installed app kit. The classes are read from the app's
  # own stylesheets, because every kit has different ones.
  class AgentGuide
    START = "<!-- railsui:start -->"
    FINISH = "<!-- railsui:end -->"
    BLOCK = /#{Regexp.escape(START)}.*?#{Regexp.escape(FINISH)}/m

    # Leaves out classes that belong to other libraries, such as Trix
    GROUPS = {
      "Buttons" => /\Abtn(-|\z)/,
      "Forms" => /\Aform-/,
      "Headings" => /\A(h[1-6]|display-\d|heading-.+)\z/,
      "Cards" => /\Acard(-|\z)/,
      "Badges" => /\Abadge(-|\z)/,
      "Alerts" => /\Aalert(-|\z)/,
      "Tables" => /\Atable(-|\z)/,
      "Avatars" => /\Aavatar(-|\z)/,
      "Icon boxes" => /\Aicon-box(-|\z)/,
      "Dropdowns" => /\Adropdown-/,
      "Navigation" => /\A(rui-|admin-)?nav-link/
    }.freeze

    def initialize(root: Rails.root, theme: Railsui::Configuration.load!.theme)
      @root = Pathname(root)
      @theme = theme
    end

    def write
      write_block(agents_path, content)
      write_block(claude_path, "@AGENTS.md") unless claude_reads_agents?
    end

    def installed?
      agents_path.exist? && agents_path.read.match?(BLOCK)
    end

    def classes
      @classes ||= begin
        css = @root.glob("app/assets/stylesheets/railsui/*.css").sort.map(&:read).join("\n")
        selectors = css.gsub(%r{/\*.*?\*/}m, "").scan(/([^{};]+)\{/).join("\n")
        names = selectors.scan(/(?:\.|@utility\s+)([a-z][a-z0-9-]*)/).flatten.uniq.sort

        GROUPS.transform_values { |pattern| names.grep(pattern) }.reject { |_, found| found.empty? }
      end
    end

    def content
      <<~MARKDOWN
        ## UI: Rails UI (#{@theme} app kit)

        This app uses [Rails UI](https://railsui.com) with Tailwind CSS. Build new
        screens from it, so that they match the ones already here.

        Before writing UI:

        1. Look for a similar screen or partial in `app/views` and follow it.
        2. For components, copy the markup from the gem. `bundle show railsui` prints
           its folder, and the examples are in `app/views/railsui/themes/#{@theme}/components`.
           In development, `/railsui` shows them in the browser.

        Rules:

        - Use the classes below, then Tailwind utilities for layout and spacing. Don't
          invent component classes: if a name is not listed here, it has no styles.
        - Use `primary-*` and `secondary-*` colors for the brand, not a fixed color.
        - Include `dark:` variants when the screens around it have them.
        - Build forms with `form_with(model: record, builder: Railsui::FormBuilder)`. It
          adds labels, help text and errors, so don't write those by hand. Options:
          `label:`, `help:`, `placeholder:` and `required:`.
        - Use `icon "name", class: "size-5"` for icons. The names are from Heroicons.
        - Don't edit `app/views/rui` or `app/assets/stylesheets/railsui`. Updating Rails UI
          replaces them. Copy a page from `app/views/rui` elsewhere to change it.

        Classes in this app:

        #{classes.map { |group, names| "- #{group}: #{names.map { |name| "`#{name}`" }.join(", ")}" }.join("\n")}

        Run `rails g railsui:agents` to refresh this section. Changes inside it are replaced.
      MARKDOWN
    end

    private

    def agents_path = @root.join("AGENTS.md")

    def claude_path = @root.join("CLAUDE.md")

    # Claude Code reads CLAUDE.md, which can import other files or be a link
    def claude_reads_agents?
      return false unless claude_path.exist?

      claude_path.symlink? || claude_path.read.include?("@AGENTS.md")
    end

    # Only touches what is between the markers, as the rest belongs to the app
    def write_block(path, text)
      block = "#{START}\n#{text.strip}\n#{FINISH}"
      existing = path.exist? ? path.read : ""

      updated = if existing.match?(BLOCK)
        existing.sub(BLOCK) { block }
      elsif existing.strip.empty?
        "#{block}\n"
      else
        "#{existing.rstrip}\n\n#{block}\n"
      end
      path.write(updated)
    end
  end
end
