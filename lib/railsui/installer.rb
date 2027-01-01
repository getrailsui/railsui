# frozen_string_literal: true

require "fileutils"

module Railsui
  # Copies one page, partial, layout, example or Stimulus controller of the app
  # kit into an app, with the partials, images and controllers it needs. `plan`
  # says what would change and writes nothing; `apply` does it. Files that are
  # already there and differ are only replaced when asked.
  #
  # Pages go to app/views/rui/pages, where the installer puts them, and get their
  # route and their place in config/railsui.yml. Give `to:` to copy a page or an
  # example into the app's own views instead.
  class Installer
    class Error < StandardError; end

    # status is :create, :identical or :changed
    # keyword_init: Ruby 3.1, which the gem supports, needs it
    Copy = Struct.new(:from, :to, :status, :text, keyword_init: true) # standard:disable Style/RedundantStructKeywordInit
    Plan = Struct.new(:entry, :copies, :edits, :notes, keyword_init: true) do # standard:disable Style/RedundantStructKeywordInit
      def to_text(root)
        lines = ["Plan for #{entry.id}:"]
        copies.each do |copy|
          label = {create: "create", identical: "same  ", changed: "CHANGED"}.fetch(copy.status)
          lines << "  #{label} #{copy.to.relative_path_from(root)}"
        end
        edits.each { |edit| lines << "  edit   #{edit[:description]}" }
        lines << "  (nothing to do: the app has all of it)" if copies.none? { |copy| copy.status != :identical } && edits.empty?
        lines + notes.map { |note| "Note: #{note}" }
      end

      def conflicts = copies.select { |copy| copy.status == :changed }
    end

    PAGE_TYPES = %w[pages shared layouts].freeze
    PARTIAL = /render\s*\(?\s*(?:(?:partial|layout):\s*)?["']((?:layouts\/)?rui\/[\w\/-]+)["']/
    IMAGE = /["'](railsui\/[\w\/.-]+\.(?:png|jpe?g|svg|webp|gif|avif))["']/
    # "railsui/photos/#{file}.jpg": the file is picked at render time, so copy the folder
    IMAGE_FOLDER = /["'](railsui\/[\w\/-]+)\/[\w.-]*#\{/
    IMAGE_FILES = "*.{png,jpg,jpeg,svg,webp,gif,avif}"
    ROUTES_DRAW = /^Rails\.application\.routes\.draw do[^\n]*\n/
    CONTROLLER_ATTRIBUTES = [/data-controller="([\w\s-]+)"/, /\bcontroller:\s*["']([\w\s-]+)["']/].freeze

    def initialize(library:, root: Rails.root)
      @library = library
      @root = Pathname(root)
      @kit = library.kit_path
    end

    def plan(name, to: nil)
      entry = resolve(name)
      @copies = {}
      @edits = []
      @notes = []
      @registering = []

      case entry.type
      when *PAGE_TYPES then plan_view(entry, to)
      when *Library::DOCS then plan_example(entry, to)
      when "controllers" then plan_controller(entry.name)
      else raise Error, "#{entry.id} can't be added. Add pages, partials, layouts, examples and Stimulus controllers."
      end

      Plan.new(entry: entry, copies: @copies.values, edits: @edits, notes: @notes.uniq)
    end

    # Returns the plan, with what it did
    def apply(plan, overwrite: false)
      if plan.conflicts.any? && !overwrite
        raise Error, "These files are in the app and differ from Rails UI: " \
          "#{plan.conflicts.map { |copy| copy.to.relative_path_from(@root) }.join(", ")}. " \
          "Keep them, or add again with overwrite to replace them."
      end

      written = []
      plan.copies.each do |copy|
        next if copy.status == :identical

        copy.to.dirname.mkpath
        copy.text ? copy.to.write(copy.text) : FileUtils.cp(copy.from, copy.to)
        written << copy.to.relative_path_from(@root).to_s
      end
      plan.edits.each do |edit|
        edit[:apply].call
        written << edit[:description]
      end
      plan
    rescue Error
      raise
    rescue => e
      done = written.any? ? " It had already done: #{written.join(", ")}." : " Nothing was written."
      raise Error, "Adding #{plan.entry.id} stopped: #{e.message}.#{done}"
    end

    private

    def resolve(name)
      result = @library.find(name)
      return result.entry if result.entry

      if result.matches.any?
        raise Error, "#{name.inspect} fits more than one thing: #{result.matches.map(&:id).join(", ")}."
      end

      hint = result.suggestions.any? ? " Similar names: #{result.suggestions.map(&:id).join(", ")}." : ""
      raise Error, "Nothing is called #{name.inspect}.#{hint}"
    end

    def plan_view(entry, to)
      default = @root.join("app", entry.path.relative_path_from(@kit))
      target = to ? target_for(to) : default
      add_copy(entry.path, target)
      follow(entry.path.read)
      return unless entry.type == "pages"

      layout = layout_for(entry.name)
      add_view_dependency(@kit.join("views/layouts/rui/#{layout}.html.erb")) if layout

      if to
        @notes << "#{to} is a copy, so updating Rails UI won't change it. Render it from your own controller" \
          "#{" with `layout \"rui/#{layout}\"`" if layout}, and add its route."
      else
        plan_page_wiring(entry.name)
      end
    end

    def plan_example(entry, to)
      snippets = @library.snippets(entry)
      erb = snippets.find { |format, _, code| format == "erb" && @library.valid_erb?(code) }
      html = snippets.find { |format, _, _| format == "html" }
      format, _, code = erb || html
      raise Error, "#{entry.id} has no ERB or HTML to copy." unless code

      target = to ? target_for(to) : @root.join("app/views/components/_#{entry.name.tr("/", "_").tr("-", "_")}.html.erb")
      add_copy(nil, target, text: code.strip + "\n")
      follow(code)
      @notes << "Copied the #{format.upcase} of #{entry.id}. Render it with `render \"#{partial_name(target)}\"`." if partial_name(target)
    end

    # Partials, images and kit controllers that a view needs, all the way down
    def follow(text)
      text.scan(PARTIAL).flatten.uniq.each do |name|
        *dirs, base = name.split("/")
        add_view_dependency(@kit.join("views", *dirs, "_#{base}.html.erb"))
      end

      text.scan(IMAGE).flatten.uniq.each do |image|
        source = @kit.join("images", image)
        source.exist? ? add_copy(source, @root.join("app/assets/images", image)) : nil
      end

      text.scan(IMAGE_FOLDER).flatten.uniq.each do |folder|
        @kit.join("images", folder).glob(IMAGE_FILES).sort.each do |source|
          add_copy(source, @root.join("app/assets/images", source.relative_path_from(@kit.join("images"))))
        end
      end

      CONTROLLER_ATTRIBUTES.flat_map { |pattern| text.scan(pattern).flatten }.flat_map(&:split).uniq.each do |name|
        plan_controller(name)
      end
    end

    def add_view_dependency(path)
      return unless path.exist?

      target = @root.join("app", path.relative_path_from(@kit))
      return if @copies.key?(target)

      add_copy(path, target)
      follow(path.read)
    end

    def plan_controller(name)
      file = "#{name.tr("-", "_")}_controller.js"
      source = @kit.join("javascript/controllers/railsui", file)
      unless source.exist?
        known = @library.entries("controllers").any? { |entry| entry.name == name }
        own = @root.glob("app/javascript/controllers/**/#{file}").any?
        @notes << "This uses a \"#{name}\" Stimulus controller that the app doesn't have. Add one, or leave it out." unless known || own
        return
      end

      add_copy(source, @root.join("app/javascript/controllers/railsui", file))
      register_controller(name, file)
    end

    def register_controller(name, file)
      return if @registering.include?(name)

      @registering << name
      index = @root.join("app/javascript/controllers/railsui/index.js")
      unless index.exist?
        @notes << "Register the \"#{name}\" controller in your Stimulus setup."
        return
      end
      return if index.read.match?(/register\(\s*["']#{Regexp.escape(name)}["']/)

      text = index.read
      from = text.include?("from \"./") ? "./#{file.delete_suffix(".js")}" : "controllers/railsui/#{file.delete_suffix(".js")}"
      semicolon = text.match?(/register\([^)]*\);/) ? ";" : ""
      constant = "#{name.underscore.camelize}Controller"
      lines = "\nimport #{constant} from \"#{from}\"#{semicolon}\napplication.register(\"#{name}\", #{constant})#{semicolon}\n"

      @edits << {description: "app/javascript/controllers/railsui/index.js: register #{name}",
                 apply: -> { index.write(index.read.chomp + "\n" + lines) }}
    end

    def plan_page_wiring(page)
      config = Railsui::Configuration.load!
      unless config.pages.include?(page)
        @edits << {description: "config/railsui.yml: add #{page} to pages",
                   apply: -> {
                     fresh = Railsui::Configuration.load!
                     fresh.pages = fresh.pages + [page]
                     fresh.save(skip_build: true)
                   }}
      end

      routes = @root.join("config/routes.rb")
      return unless routes.exist?
      return if routes.read.match?(/get\s+["']#{Regexp.escape(page)}["'],\s*to:\s*["']pages##{Regexp.escape(page)}["']/)

      line = "    get \"#{page}\", to: \"pages##{page}\"\n"
      unless routes.read.match?(/^\s*namespace :rui do\r?\n/) || routes.read.match?(ROUTES_DRAW)
        @notes << "Add the route to config/routes.rb yourself, inside `namespace :rui do`: #{line.strip}"
        return
      end

      @edits << {description: "config/routes.rb: add #{line.strip} in namespace :rui",
                 apply: -> {
                   text = routes.read
                   text = if text.match?(/^\s*namespace :rui do\r?\n/)
                     text.sub(/^(\s*namespace :rui do\r?\n)/) { "#{$1}#{line}" }
                   else
                     text.sub(ROUTES_DRAW) { "#{$&}  namespace :rui do\n#{line}  end\n\n" }
                   end
                   routes.write(text)
                 }}
    end

    # A path the agent or person gave: it has to stay in the app's views
    def target_for(to)
      raise Error, "Give a path inside the app, such as app/views/projects/index.html.erb, not #{to}." if Pathname(to).absolute?

      target = @root.join(to).cleanpath
      views = @root.join("app/views").cleanpath
      unless target.to_s.start_with?("#{views}/")
        raise Error, "#{to} is outside app/views. Rails UI only adds views there."
      end
      raise Error, "#{to} is a folder. Give a file name, such as #{File.join(to, "index.html.erb")}." if target.directory?

      target
    end

    # The same choice as the pages controller the installer adds
    def layout_for(page)
      details = Railsui::Pages.all_pages.dig(@library.theme, page) || {}
      candidates = []
      candidates << "railsui_#{details["layout"]}" if details["layout"].present?
      candidates << "railsui_admin" if details["namespace"] == "admin"
      candidates << "railsui"
      candidates.find { |name| @kit.join("views/layouts/rui/#{name}.html.erb").exist? }
    end

    def add_copy(from, to, text: nil)
      return if @copies.key?(to)

      wanted = text || from.read
      status = if !to.exist? then :create
      elsif to.binread == wanted.b then :identical
      else :changed
      end
      @copies[to] = Copy.new(from: from, to: to, status: status, text: text)
    end

    def partial_name(target)
      relative = target.relative_path_from(@root.join("app/views")).to_s
      return if relative.start_with?("..") || !File.basename(relative).start_with?("_")

      relative.delete_suffix(".html.erb").sub(%r{(\A|/)_}, '\1')
    end
  end
end
