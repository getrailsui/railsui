# frozen_string_literal: true

require "json"

module Railsui
  # Writes instructions for coding agents, so that the UI they write uses the
  # installed app kit. The classes are read from the app's own stylesheets, because
  # every kit has different ones. `write` adds them to AGENTS.md. `write_all` also
  # adds rules for Cursor and Claude Code, and an index of the kit in llms.txt.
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
      app/assets/stylesheets/railsui
      app/assets/images/railsui
      app/javascript/controllers/railsui
    ].freeze

    AGENTS = "AGENTS.md"
    CURSOR = ".cursor/rules/railsui.mdc"
    CLAUDE = ".claude/rules/railsui.md"
    # Cursor reads skills from .claude/skills too
    SKILL = ".claude/skills/railsui/SKILL.md"
    INDEX = "llms.txt"
    # Where Claude Code and Cursor look for a project's MCP servers
    MCP_CONFIGS = %w[.mcp.json .cursor/mcp.json].freeze
    MCP_SERVER = {"command" => "bin/rails", "args" => ["railsui:mcp"]}.freeze

    # The files that make an agent load the rules
    UI_FILES = %w[
      app/views/**/*
      app/components/**/*
      app/helpers/**/*
      app/javascript/**/*
      app/assets/stylesheets/**/*
      app/assets/tailwind/**/*
    ].freeze

    def initialize(root: Rails.root, theme: Railsui::Configuration.load!.theme)
      @root = Pathname(root)
      @theme = theme
    end

    def write
      check_install
      write_block(agents_path, content)
      write_block(claude_path, "@AGENTS.md") unless claude_reads_agents?
    end

    # Returns the paths it wrote
    def write_all
      check_install
      written = files.each { |file, (text, header)| write_block(@root.join(file), text.call, header: header) }.keys
      mcp? ? written + write_mcp_configs : written
    end

    # Adds the server to each file and leaves the other servers in it alone
    def write_mcp_configs
      MCP_CONFIGS.filter_map do |file|
        path = @root.join(file)
        config = path.exist? ? JSON.parse(path.read) : {}
        next unless config.is_a?(Hash)

        servers = config["mcpServers"] ||= {}
        # An entry already there is the developer's, whatever its command: leave it
        next if !servers.is_a?(Hash) || servers.key?("railsui")

        servers["railsui"] = MCP_SERVER
        path.dirname.mkpath
        path.write(JSON.pretty_generate(config) + "\n")
        file
      rescue JSON::ParserError
        nil
      end
    end

    # The app bundles the mcp gem, which `bin/rails railsui:mcp` needs
    def mcp?
      read(@root.join("Gemfile.lock")).match?(/^    mcp \(/)
    end

    # Updates the files that are already there, such as after a change of app kit
    def refresh
      present = files.select { |file, _| read(@root.join(file)).include?(START) }
      return if present.empty?

      check_install
      present.each { |file, (text, _)| write_block(@root.join(file), text.call) }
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
        2. #{lookup_steps.gsub("\n", "\n   ")}

        Rules:

        - Use the classes below, then Tailwind utilities for layout and spacing. Don't
          invent component classes: if a name is not listed here, look for it in
          `app/assets/stylesheets` before using it.
        - #{controller_rule}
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

    # For Cursor and Claude Code, which load it next to the file they work on
    def rules
      <<~MARKDOWN
        # Rails UI (#{@theme} app kit)

        Look up the real source before you write UI. Don't guess Tailwind classes,
        helper names or controller names.

        #{lookup_steps}

        Rules:

        - Look for a similar screen in `app/views` first and follow it.
        - Use component classes such as `btn btn-primary`, then Tailwind utilities for layout
          and spacing. `bin/rails railsui:list classes` prints every component class.
        - #{color_rule}
        - Include `dark:` variants when the screens around it have them.
        - Build forms with `form_with(model: record, builder: Railsui::FormBuilder)`.
          `bin/rails railsui:list form_builder` prints its methods.
        - Render icons with `icon "name", class: "size-5"`. Check the name with
          `bin/rails railsui:list icons arrow`.
        - #{controller_rule}
        - #{addon_rule}
        - #{email_rule}
        - Don't add or edit files in these folders, because updating Rails UI replaces them:
          #{REPLACED.map { |folder| "`#{folder}`" }.join(", ")}.

        `llms.txt` lists everything by name. Run `rails g railsui:ai` to refresh this file.
      MARKDOWN
    end

    # The steps to build a screen, where the rules only say what there is.
    # Claude Code and Cursor load it when the user asks for UI.
    def skill
      <<~MARKDOWN
        # Build a screen with Rails UI (#{@theme} app kit)

        Use these steps for a new screen, or a form, modal or other part of one. The
        aim is a screen that looks like it came with the kit.

        ## 1. Start from a kit page

        Don't start from a blank file. Pick the page closest to what was asked for and
        print it, such as:

        ```bash
        bin/rails railsui:show pages/#{library.entries("pages").last.name}
        ```

        The pages of this kit:

        #{library.entries("pages").map { |entry| "- #{entry.name}#{": #{entry.note}" if entry.note}" }.join("\n")}

        Copy it into the app's own views, such as `app/views/projects/index.html.erb`.
        Keep its structure and classes, and remove the sections that weren't asked for.

        Kit pages set `content_for :header` and `content_for :body_classes`, which the
        layouts in `app/views/layouts/rui` show. If the app's layout doesn't, move that
        markup into the view or give the controller a layout that does.

        ## 2. Add the parts it doesn't have

        Search for each part and copy its source:

        ```bash
        bin/rails railsui:list modal
        bin/rails railsui:show #{sample_component}
        ```

        Pages render partials from `rui/shared`. Render the same ones; don't copy them.

        ## 3. Use the app's data

        - Replace the sample text and lists with the app's records. Keep the markup.
        - Build forms with `form_with(model: record, builder: Railsui::FormBuilder)`. It adds
          the label, help text and errors, so don't write those by hand.
          `bin/rails railsui:list form_builder` prints its methods.
        - Link to the app's routes, not `#` or the `rui_*` paths of the kit pages.
        - Check icon names with `bin/rails railsui:list icons NAME`.

        ## Emails

        #{email_rule} Keep the layout and the helpers they use, and change the text.

        ## 4. Check before you finish

        - Every class is a Tailwind utility or is in `bin/rails railsui:list classes`.
          Don't invent one.
        - #{color_rule}
        - Include `dark:` variants when the page you copied has them.
        - #{controller_rule}
        - Nothing was added to or changed in #{REPLACED.map { |folder| "`#{folder}`" }.join(", ")}.
          Updating Rails UI replaces those folders.
        - Open the screen in the browser if you can, and compare it with the kit page.

        Run `rails g railsui:ai` to refresh this file.
      MARKDOWN
    end

    # Names only. The lookup commands print the source.
    def index
      <<~MARKDOWN
        # Rails UI

        > What this app can use from Rails UI #{Railsui::VERSION} with the #{@theme} app kit.
        > Print the source of any name with `bin/rails railsui:show NAME`,
        > such as `bin/rails railsui:show #{sample_component}`.

        #{index_sections.compact.join("\n\n")}

        Run `rails g railsui:ai` to refresh this file.
      MARKDOWN
    end

    # The kit, its colors and its component classes, for the MCP server's theme tool
    def theme_summary
      check_install
      <<~MARKDOWN
        # #{@theme.to_s.titleize} app kit

        #{color_rule}

        ## Theme tokens

        #{token_lines.join("\n")}

        ## Component classes

        #{classes.map { |group, names| "- #{group}: #{names.join(", ")}" }.join("\n")}

        Use these classes, then Tailwind utilities for layout and spacing. Build forms with
        `form_with(model: record, builder: Railsui::FormBuilder)` and icons with `icon "name"`
        (Heroicons names).
      MARKDOWN
    end

    private

    def check_install
      return unless @theme.blank? || classes.empty?

      raise Error, "Rails UI is not installed in this app yet. Run `rails railsui:install` first."
    end

    # Each file with its text, and the header it needs when it is new
    def files
      {
        AGENTS => [method(:content)],
        CURSOR => [method(:rules), <<~YAML],
          ---
          description: Rails UI components, classes, helpers and Stimulus controllers. Use when writing or changing UI.
          globs: #{UI_FILES.join(",")}
          alwaysApply: false
          ---
        YAML
        CLAUDE => [method(:rules), <<~YAML],
          ---
          paths:
          #{UI_FILES.map { |glob| "  - \"#{glob}\"" }.join("\n")}
          ---
        YAML
        SKILL => [method(:skill), <<~YAML],
          ---
          name: railsui
          description: Build or change a screen, page, form, modal or other UI in this Rails app with Rails UI. Use when asked for new UI, such as "add a settings page" or "build a projects index".
          ---
        YAML
        INDEX => [method(:index)]
      }
    end

    def library = @library ||= Railsui::Library.new(root: @root, theme: @theme)

    def sample_component = library.entries("components").find { |entry| entry.name.start_with?("modal/") }.id

    def lookup_steps
      <<~MARKDOWN.strip
        #{mcp_steps}Find the component and copy its source. These commands print it from the gem:

        ```bash
        bin/rails railsui:list            # what there is
        bin/rails railsui:list modal      # search by name
        bin/rails railsui:show #{sample_component}
        bin/rails railsui:show pages/#{library.entries("pages").first.name}
        ```

        `show` also takes a controller, helper, icon, class or token.
        In development, `/railsui` shows the components in the browser.
      MARKDOWN
    end

    def mcp_steps
      return "" unless mcp?

      <<~MARKDOWN
        This app has the Rails UI MCP server (`bin/rails railsui:mcp`). When you have its tools,
        use them: `railsui_search` and `railsui_show` to find and read source, `railsui_theme`
        for the kit's colors and classes, and `railsui_plan_add` then `railsui_add` to copy a
        page or example into the app with the partials, images and controllers it needs.
        In Codex, add it with `codex mcp add railsui -- bin/rails railsui:mcp`.

        Without the tools:

      MARKDOWN
    end


    def controller_rule
      "The app already registers the controllers in `bin/rails railsui:list controllers`. " \
        "Skip the `import` and `application.register` lines that some examples show."
    end

    def email_rule
      "For an email, start from the ready-made ones in `bin/rails railsui:list mailers`. " \
        "If `app/views/railsui_mailer` is missing, run `rails g railsui:emails` first, then copy one there."
    end

    def addon_rule
      missing = {"tables" => "railsui_tables", "charts" => "railsui_charts"}.reject { |_, name| library.addons.include?(name) }
      return "For data tables and charts, use the `railsui_table` and `railsui_chart` helpers." if missing.empty?

      "This app doesn't have #{missing.values.map { |name| "`#{name}`" }.join(" or ")}. " \
        "Don't call #{missing.values.map { |name| "`#{name.delete_suffix("s")}`" }.join(" or ")} helpers unless you add the gem first."
    end

    def index_sections
      [
        *Railsui::Library::DOCS.map { |type| section(type, grouped_names(type)) },
        section("pages", library.entries("pages").map { |entry| "- #{entry.name}: #{entry.note}" }),
        section("shared", grouped_names("shared"), "Render them as `rui/shared/NAME`."),
        section("layouts", [names("layouts")]),
        section("mailers", grouped_names("mailers"), "`rails g railsui:emails` adds them to `app/views/railsui_mailer`."),
        section("controllers", [names("controllers")]),
        section("helpers", signatures("helpers") { |entry| !addon_helper?(entry) }),
        section("form_builder", [names("form_builder")]),
        addon_section("Table", "railsui_tables"),
        addon_section("Chart", "railsui_charts"),
        section("tokens", token_lines),
        section("classes", classes.map { |group, found| "- #{group}: #{found.join(", ")}" }),
        section("icons", ["#{library.entries("icons").size} Heroicons. Search them with `bin/rails railsui:list icons arrow`."])
      ]
    end

    def section(type, lines, note = nil)
      return if lines.all?(&:blank?)

      ["## #{Railsui::Library::TYPES[type]} (#{type})", "", *([note, ""] if note), *lines].join("\n")
    end

    def names(type) = library.entries(type).map(&:name).join(", ")

    # "modal/base" and "modal/with_form" become "- modal: base, with_form"
    def grouped_names(type)
      grouped = library.entries(type).map { |entry| entry.name.rpartition("/").values_at(0, 2) }.group_by(&:first)
      grouped.map do |folder, found|
        list = found.map(&:last).join(", ")
        folder.empty? ? "- #{list}" : "- #{folder}/: #{list}"
      end
    end

    def signatures(type, &filter)
      library.entries(type).select(&filter).map { |entry| "- `#{entry.name}#{entry.note}`" }
    end

    def addon_helper?(entry) = entry.name.match?(/\Arailsui_(?!meta_tags|head|launcher|body_classes)/)

    # The helpers of a gem and its Pro version
    def addon_section(title, name)
      return "## #{title} helpers\n\nNot in this app. The `#{name}` gem adds them." unless library.addons.include?(name)

      found = signatures("helpers") { |entry| entry.path.to_s.match?(%r{/lib/#{name}(_pro)?/}) }
      ["## #{title} helpers (helpers)", "", *found].join("\n")
    end

    # Palettes have eleven shades, so give them as a range
    def token_lines
      groups = library.entries("tokens").group_by { |entry| entry.name.sub(/-\d+\z/, "") }
      groups.map do |name, found|
        next "- --#{name}: #{found.first.note}" if found.one?

        "- --#{name}-*: #{found.map { |entry| entry.name[/\d+\z/] }.join(", ")}. Use as `bg-#{name.delete_prefix("color-")}-#{found.first.name[/\d+\z/]}`."
      end
    end

    def css
      @css ||= @root.glob("app/assets/stylesheets/railsui/*.css").sort.map { |path| path.read.scrub }.join("\n")
    end

    # Not every kit has brand colors
    def color_rule
      palettes = %w[primary secondary].select { |name| css.include?("--color-#{name}-500:") }
      return "Use the colors of the screens around it. This kit has no `primary-*` colors." if palettes.empty?

      "Use #{palettes.map { |name| "`#{name}-*`" }.join(" and ")} colors for the brand, not a fixed color."
    end

    def agents_path = @root.join(AGENTS)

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
    def write_block(path, text, header: nil)
      block = "#{START}\n#{text.strip}\n#{FINISH}".b
      existing = read(path)
      # With a marker missing, it isn't clear which text is ours to replace
      unless [[], [START, FINISH]].include?(existing.scan(Regexp.union(START, FINISH)))
        raise Error, "#{path.basename} should have one #{START} and one #{FINISH} after it. Fix or remove them and try again."
      end

      updated = if existing.match?(BLOCK)
        existing.sub(BLOCK) { block }
      elsif existing.strip.empty?
        "#{header}#{"\n" if header}".b + "#{block}\n".b
      else
        "#{existing.rstrip}\n\n#{block}\n"
      end
      path.dirname.mkpath
      path.binwrite(updated)
    end
  end
end
