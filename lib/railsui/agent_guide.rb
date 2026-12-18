# frozen_string_literal: true

module Railsui
  # Writes instructions for coding agents to the app's AGENTS.md, so that the UI
  # they write uses the installed app kit. The classes are read from the app's
  # own stylesheets, because every kit has different ones.
  class AgentGuide
    class Error < StandardError; end

    START = "<!-- railsui:start -->"
    FINISH = "<!-- railsui:end -->"
    BLOCK = /#{Regexp.escape(START)}.*?#{Regexp.escape(FINISH)}/m

    # Leaves out classes that belong to other libraries, such as Trix
    GROUPS = {
      "Buttons" => /\Abtn(-|\z)/,
      "Forms" => /\Aform-/,
      "Headings" => /\A(h[1-6]|display-\d|heading)(-|\z)/,
      "Cards" => /\Acard(-|\z)/,
      "Badges" => /\Abadge(-|\z)/,
      "Alerts" => /\Aalert(-|\z)/,
      "Tables" => /\Atable(-|\z)/,
      "Avatars" => /\Aavatar(-|\z)/,
      "Icon boxes" => /\Aicon-box(-|\z)/,
      "Dropdowns" => /\Adropdown-/,
      "Navigation" => /\A([a-z]+-)*nav-link/,
      "Progress" => /\Aprogress(-|\z)/,
      "Dividers" => /\Adivider(-|\z)/,
      "Chat" => /\Achat(-|\z)/
    }.freeze

    # What the update generator deletes or overwrites
    REPLACED = %w[
      app/views/rui
      app/views/layouts/rui
      app/views/railsui_mailer
      app/assets/stylesheets/railsui
      app/assets/images/railsui
      app/javascript/controllers/railsui
    ].freeze

    def initialize(root: Rails.root, theme: Railsui::Configuration.load!.theme)
      @root = Pathname(root)
      @theme = theme
    end

    def write
      if @theme.blank? || classes.empty?
        raise Error, "Rails UI is not installed in this app yet. Run `rails railsui:install` first."
      end

      write_block(agents_path, content)
      write_block(claude_path, "@AGENTS.md") unless claude_reads_agents?
    end

    def installed?
      agents_path.exist? && read(agents_path).include?(START)
    end

    def classes
      @classes ||= begin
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
           Those files are documentation pages: copy only what is inside
           `content_for :html`, and change `<%%` to `<%`. In development, `/railsui`
           shows them in the browser.

        Rules:

        - Use the classes below, then Tailwind utilities for layout and spacing. Don't
          invent component classes: if a name is not listed here, look for it in
          `app/assets/stylesheets` before using it.
        - #{color_rule}
        - Include `dark:` variants when the screens around it have them.
        - Build forms with `form_with(model: record, builder: Railsui::FormBuilder)`. For
          text fields, selects and files it adds the label, help text and errors, so don't
          write those by hand. Options: `label:`, `help:`, `placeholder:` and `required:`.
          For `select` they go in the last hash:
          `f.select :role, choices, {}, { label: "Role", help: "Pick one" }`.
        - `check_box` and `radio_button` need `label:`, and don't show help text or errors. Add
          `f.form_help "text"` and `f.error_message(:name)` below them. `switch_field` shows
          errors, but not help text.
        - Use `icon "name", class: "size-5"` for icons. The names are from Heroicons.
        - Don't add or edit files in these folders, because updating Rails UI replaces them.
          Copy a page from `app/views/rui` elsewhere to change it.
        #{REPLACED.map { |folder| "  - `#{folder}`" }.join("\n")}

        Classes in this app:

        #{classes.map { |group, names| "- #{group}: #{names.map { |name| "`#{name}`" }.join(", ")}" }.join("\n")}

        Run `rails g railsui:agents` to refresh this section. Changes inside it are replaced.
      MARKDOWN
    end

    private

    def css
      @css ||= @root.glob("app/assets/stylesheets/railsui/*.css").sort.map { |path| path.read.scrub }.join("\n")
    end

    # Not every kit has brand colors
    def color_rule
      palettes = %w[primary secondary].select { |name| css.include?("--color-#{name}-500:") }
      return "Use the colors of the screens around it. This kit has no `primary-*` colors." if palettes.empty?

      "Use #{palettes.map { |name| "`#{name}-*`" }.join(" and ")} colors for the brand, not a fixed color."
    end

    def agents_path = @root.join("AGENTS.md")

    def claude_path = @root.join("CLAUDE.md")

    # Claude Code reads CLAUDE.md, which can import AGENTS.md. Either file can
    # also be a link to the other one.
    def claude_reads_agents?
      return false unless claude_path.exist?

      claude_path.realpath == agents_path.realpath || read(claude_path).include?("@AGENTS.md")
    end

    # As bytes, because the app's own text can be in any encoding
    def read(path) = path.exist? ? path.binread : "".b

    # Only touches what is between the markers, as the rest belongs to the app
    def write_block(path, text)
      block = "#{START}\n#{text.strip}\n#{FINISH}".b
      existing = read(path)
      # With a marker missing, it isn't clear which text is ours to replace
      unless [[], [START, FINISH]].include?(existing.scan(Regexp.union(START, FINISH)))
        raise Error, "#{path.basename} should have one #{START} and one #{FINISH} after it. Fix or remove them and try again."
      end

      updated = if existing.match?(BLOCK)
        existing.sub(BLOCK) { block }
      elsif existing.strip.empty?
        "#{block}\n"
      else
        "#{existing.rstrip}\n\n#{block}\n"
      end
      path.binwrite(updated)
    end
  end
end
