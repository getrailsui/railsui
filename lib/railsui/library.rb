# frozen_string_literal: true

require "ripper"
require "did_you_mean"
# The lookup commands run before Rails loads all of these
require "active_support"
require "active_support/core_ext/object/blank"
require "active_support/core_ext/string"

module Railsui
  # Finds the source of everything an app can use from Rails UI: the examples,
  # pages and controllers of its app kit, the helpers, icons, colors and classes.
  # It reads the files each time, so that there is no list to keep up to date.
  class Library
    TYPES = {
      "components" => "Component examples",
      "forms" => "Form field examples",
      "content" => "Typography, image and table examples",
      "scaffolds" => "CRUD view examples",
      "authentication" => "Sign in and account examples",
      "mailers" => "Ready-made emails, from `rails g railsui:emails`",
      "pages" => "Full page templates",
      "shared" => "Partials used by the pages",
      "layouts" => "Layouts used by the pages",
      "controllers" => "Stimulus controllers",
      "helpers" => "View helpers",
      "form_builder" => "Methods of Railsui::FormBuilder",
      "tokens" => "Tailwind theme values",
      "classes" => "Component classes",
      "icons" => "Icons for the icon helper"
    }.freeze

    DOCS = %w[components forms content scaffolds authentication].freeze

    # Separate gems, so an app has these helpers only when it bundles them
    ADDONS = %w[railsui_tables railsui_tables_pro railsui_charts railsui_charts_pro].freeze

    FORMATS = %w[html erb js css ruby bash].freeze
    ERB_TAG = /<%%.*?%>|<%(.*?)%>/m
    BLOCK_START = /\A(?:(?:if|unless|case|while|until|begin|for)\b|.*\bdo\s*(?:\|[^|]*\|)?\z)/m

    # `note` is a short text for lists: a description or the arguments of a method
    Entry = Struct.new(:type, :name, :path, :note, :text) do
      def id = "#{type}/#{name}"

      def source = text || path.read
    end

    # What `show` found: one entry, or the ones to choose from, or similar names
    Result = Struct.new(:entry, :matches, :suggestions)

    def initialize(root: Rails.root, theme: Railsui::Configuration.load!.theme, gems: nil)
      @root = Pathname(root)
      @theme = theme.to_s
      @gems = gems || [*ADDONS, "railsui_icon"].filter_map { |name|
        spec = Gem.loaded_specs[name]
        [name, spec.full_gem_path] if spec
      }.to_h
    end

    attr_reader :theme

    def entries(type = nil)
      return TYPES.keys.flat_map { |name| entries(name) } if type.nil?

      @entries ||= {}
      @entries[type] ||= DOCS.include?(type) ? examples(type) : send(type)
    end

    def search(text)
      wanted = normalize(text)
      entries.select { |entry| normalize(entry.id).include?(wanted) }
    end

    # Accepts a full name such as "components/modal/base", or a part of it
    def find(name)
      wanted = normalize(name)
      exact = entries.find { |entry| normalize(entry.id) == wanted }
      return Result.new(exact, [exact], []) if exact

      # Hundreds of icons have the name of something else, such as "home"
      matches = entries.reject { |entry| entry.type == "icons" }
        .select { |entry| !wanted.empty? && "/#{normalize(entry.id)}/".include?("/#{wanted}/") }
      Result.new((matches.first if matches.one?), matches, matches.empty? ? similar(wanted) : [])
    end

    # The snippets of an example as [format, heading, code]. The files are pages of
    # the docs, so the code to copy is in their content_for blocks.
    def snippets(entry)
      page = entry.source
      found = []
      open = []
      heading = nil

      page.to_enum(:scan, ERB_TAG).each do
        tag = Regexp.last_match
        next if tag[1].nil? || tag[1].start_with?("#")

        code = tag[1].sub(/\A[=-]/, "").delete_suffix("-").strip
        if code.match?(/\Aend\b/)
          format, start, title = open.pop
          found << [format, title, unescape(page[start...tag.begin(0)])] if format
        elsif code.match?(BLOCK_START)
          heading = code[/heading:\s*"([^"]*)"/, 1] || heading
          open << [code[/\Acontent_for[\s(]+:(#{FORMATS.join("|")})\b/o, 1], tag.end(0), heading]
        end
      end

      found.reject { |_, _, code| code.empty? }
    end

    # Some examples use controllers of the docs, which an app doesn't have
    def missing_controllers(snippets)
      used = snippets.flat_map { |_, _, code| code.scan(/data-controller="([\w\s-]+)"/).flatten.flat_map(&:split) }
      own = @root.glob("app/javascript/controllers/**/*_controller.js").map { |path| path.basename("_controller.js").to_s.dasherize }

      used.uniq - own - entries("controllers").map(&:name)
    end

    def valid_erb?(code)
      !Ripper.sexp("def view\n#{ActionView::Template::Handlers::ERB::Erubi.new(code).src}\nend").nil?
    end

    def example?(entry) = DOCS.include?(entry.type)

    def addons = @gems.keys & ADDONS

    # Examples whose code uses a Stimulus controller, for controllers without a local copy
    def examples_using(controller)
      DOCS.flat_map { |type| entries(type) }.select { |entry|
        entry.source.match?(/data-controller="[^"]*(?<![\w-])#{Regexp.escape(controller)}(?![\w-])/)
      }
    end

    # The files the installer copies into an app for this kit
    def kit_path = Railsui::Engine.root.join("lib/generators/railsui/install/templates/themes", @theme)

    private

    def docs_path = Railsui::Engine.root.join("app/views/railsui/themes", @theme)

    def examples(type)
      views(type, docs_path.join(type)).reject { |entry| entry.name.include?("tutorial/") || snippets(entry).empty? }
    end

    def pages
      details = Railsui::Pages.all_pages.fetch(@theme, {})
      views("pages", kit_path.join("views/rui/pages")).each do |entry|
        entry.note = details.dig(entry.name, "description")
      end
    end

    def shared = views("shared", kit_path.join("views/rui/shared"))

    # The same for every app kit: email.yml gives them the kit's look
    def mailers = views("mailers", Railsui::Engine.root.join("lib/generators/railsui/emails/templates/views"))

    def layouts = views("layouts", kit_path.join("views/layouts/rui"))

    def views(type, folder)
      folder.glob("**/*.html.erb").reject(&:empty?).sort.map do |path|
        name = path.relative_path_from(folder).to_s.delete_suffix(".html.erb")
        Entry.new(type, name.sub(%r{(\A|/)_(?=[^/]+\z)}, '\1'), path)
      end
    end

    def controllers
      kit = kit_path.glob("javascript/controllers/railsui/*_controller.js").sort.map do |path|
        Entry.new("controllers", path.basename("_controller.js").to_s.dasherize, path, "app kit")
      end

      kit + registered_controllers.map { |name| stimulus_entry(name) }
    end

    # The installer writes this file, with the parts of railsui-stimulus the app loads
    def registered_controllers
      index = @root.join("app/javascript/controllers/railsui/index.js")
      return [] unless index.exist?

      index.read.scan(/application\.register\(\s*["'](railsui-[\w-]+)["']/).flatten.uniq.sort
    end

    def stimulus_entry(name)
      file = "src/#{name.underscore}.js"
      path = @root.join("node_modules/railsui-stimulus", file)
      return Entry.new("controllers", name, path, "railsui-stimulus") if path.exist?

      pins = @root.join("config/importmap.rb")
      version = pins.read[/railsui-stimulus@([\d.]+\d)/, 1] if pins.exist?
      url = "https://unpkg.com/railsui-stimulus#{"@#{version}" if version}/#{file}"
      Entry.new("controllers", name, nil, "railsui-stimulus", <<~TEXT)
        // This app loads railsui-stimulus from a CDN, so there is no local copy.
        // Source: #{url}
      TEXT
    end

    def helpers
      own = %w[theme_helper meta_tags_helper].flat_map { |file| methods_in("helpers", engine_file(file)) }
      # The installer adds these to the app's own helper
      mail = methods_in("helpers", @root.join("app/helpers/application_helper.rb"))
        .select { |entry| %w[spacer email_action email_callout].include?(entry.name) }
      icon = methods_in("helpers", gem_path("railsui_icon", "lib/railsui_icon/helpers.rb"))
      addons = self.addons.flat_map { |name|
        Pathname(@gems[name]).glob("lib/#{name}/{*_helper,adapters/*}.rb").sort
          .flat_map { |path| methods_in("helpers", path) }
          .select { |entry| entry.name.start_with?("railsui_") }
      }

      own + mail + icon + addons
    end

    def form_builder = methods_in("form_builder", engine_file("form_builder"))

    def engine_file(name) = Railsui::Engine.root.join("lib/railsui/#{name}.rb")

    def gem_path(name, file) = @gems[name] && Pathname(@gems[name]).join(file)

    # Public methods with the comment above them. Relies on `end` being indented like `def`.
    def methods_in(type, path)
      return [] unless path&.exist?

      code = path.read.scrub.split(/^\s*private$/).first
      code.scan(/((?:^ *#[^\n]*\n)*)^( *)(def ([a-z_]+[?!]?)(.*?)\n\2end$)/m).map do |comment, indent, body, name, _|
        Entry.new(type, name, path, arguments(body), "#{comment}#{indent}#{body}\n".gsub(/^#{indent}/, ""))
      end
    end

    # What is between the parentheses, which can hold more of them and span lines
    def arguments(body)
      line = body.lines.first
      return "" unless line.match?(/\Adef [a-z_]+[?!]?\(/)

      depth = 0
      list = body[body.index("(")..].each_char.take_while { |char|
        depth += {"(" => 1, ")" => -1}.fetch(char, 0)
        depth.positive?
      }
      "#{list.join.gsub(/\s+/, " ")})"
    end

    def icons
      folder = gem_path("railsui_icon", "lib/railsui_icon/icons")
      return [] unless folder

      variants = folder.glob("*/*.svg").group_by { |path| path.basename(".svg").to_s }
      variants.sort.map do |name, paths|
        kinds = paths.map { |path| path.dirname.basename.to_s }.sort
        Entry.new("icons", name, nil, kinds.join(", "), <<~ERB)
          <%= icon "#{name}", class: "size-5" %>
          <%# Variants: #{kinds.join(", ")}. Pass one as variant: :#{kinds.last}. %>
        ERB
      end
    end

    # From the app, which can have its own colors
    def tokens
      stylesheets.flat_map { |path, css|
        blocks(css, /@theme\b[^{]*/).flat_map do |block|
          # Values of keyframes inside the block aren't tokens
          block.gsub(/@keyframes[^{]*\{(?:[^{}]*\{[^{}]*\})*[^{}]*\}/, "").scan(/^\s*--([\w-]+):\s*([^;]+);/).map do |name, value|
            value = value.gsub(/\s+/, " ")
            Entry.new("tokens", name, path, value, "--#{name}: #{value};\n")
          end
        end
      }.uniq(&:name)
    end

    def classes
      Railsui::AgentGuide.new(root: @root, theme: @theme).classes.values.flatten.uniq.map do |name|
        rules = stylesheets.flat_map { |path, css|
          found = blocks(css, /^[^\n{};]*(?:\.|@utility\s+)#{Regexp.escape(name)}(?![\w-])[^{};]*/)
          found.empty? ? [] : ["/* #{path.relative_path_from(@root)} */", *found]
        }
        Entry.new("classes", name, nil, nil, "#{rules.join("\n")}\n")
      end
    end

    def stylesheets
      @stylesheets ||= @root.glob("app/assets/stylesheets/railsui/*.css").sort.to_h { |path|
        [path, path.read.scrub.gsub(%r{/\*.*?\*/}m, "")]
      }
    end

    # Rules that start with the pattern, up to their closing brace
    def blocks(css, pattern)
      found = []
      position = 0
      while (match = css.match(/#{pattern}\{/, position))
        depth = 0
        finish = css.index(/[{}]/, match.end(0) - 1)
        while finish
          depth += (css[finish] == "{") ? 1 : -1
          break if depth.zero?
          finish = css.index(/[{}]/, finish + 1)
        end
        break unless finish

        found << css[match.begin(0)..finish].strip_heredoc.strip
        position = finish + 1
      end
      found
    end

    def unescape(code)
      code.gsub(/<%%+/, "<%").gsub(/\A(?:[ \t]*\n)+/, "").rstrip.strip_heredoc
    end

    # People and agents write railsui-modal, _modal.html.erb and f.text_field
    def normalize(name)
      name.to_s.downcase.strip.sub(/\Af\./, "form_builder/")
        .sub(/(\.html)?\.erb\z|(_controller)?\.js\z/, "").tr("- ", "_").gsub(%r{(\A|/)_+}, '\1').gsub(%r{\A/+|/+\z}, "")
    end

    def similar(wanted)
      # By full name, by name, and by each part, as in "modal/base"
      dictionary = Hash.new { |hash, key| hash[key] = [] }
      entries.each do |entry|
        [entry.id, entry.name, *entry.name.split("/")].map { |name| normalize(name) }.uniq
          .each { |name| dictionary[name] << entry }
      end
      close = DidYouMean::SpellChecker.new(dictionary: dictionary.keys).correct(wanted)

      (close.flat_map { |name| dictionary[name] } + (wanted.empty? ? [] : search(wanted))).uniq.first(10)
    end
  end
end
