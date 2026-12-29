# frozen_string_literal: true

require "test_helper"

class TestLibrary < Minitest::Test
  TEMPLATES = Railsui::Engine.root.join("lib/generators/railsui/install/templates/themes")
  DOCS = Railsui::Engine.root.join("app/views/railsui/themes")
  KITS = DOCS.children.select(&:directory?).map { |path| path.basename.to_s }.sort

  def setup
    @root = Pathname(Dir.mktmpdir)
    install "hound"
  end

  def teardown = FileUtils.rm_rf(@root)

  KITS.each do |kit|
    define_method(:"test_#{kit}_finds_the_source_of_every_name") do
      install kit
      library = library(kit)

      (Railsui::Library::TYPES.keys - ["icons"]).each { |type| refute_empty library.entries(type), type }
      assert_empty library.entries.map(&:id).tally.select { |_, count| count > 1 }
      library.entries.each { |entry| refute_empty entry.source.to_s.strip, entry.id }
      (library.entries - library.entries("icons")).each { |entry| assert_same entry, library.find(entry.id).entry }
    end

    define_method(:"test_#{kit}_reads_every_snippet_of_the_docs") do
      library = library(kit)

      Railsui::Library::DOCS.flat_map { |type| library.entries(type) }.each do |entry|
        blocks = entry.source.scan(/<%=? content_for :(?:html|erb|js|css|ruby|bash)\b/).size
        snippets = library.snippets(entry)

        assert_includes 1..blocks, snippets.size, entry.id
        snippets.each { |_, _, code| refute_match(/<%%|content_for :(html|erb|js),/, code, entry.id) }
      end
    end

    define_method(:"test_#{kit}_describes_every_page") do
      pages = library(kit).entries("pages")

      assert_equal Railsui::Pages.get_pages(kit).sort, pages.map(&:name).sort
      assert_empty pages.reject(&:note)
    end
  end

  def test_snippets_are_the_exact_code_of_the_example
    snippets = library.snippets(library.find("button/base").entry)

    assert_equal [%w[html Base], %w[erb Base]], snippets.map { |snippet| snippet.first(2) }
    assert_includes snippets[0].last, %(<button type="button" class="btn btn-primary">Primary</button>)
    assert_includes snippets[1].last, %(<%= button_tag "Primary", type: "button", class: "btn btn-primary" %>)
  end

  def test_find_accepts_the_ways_a_name_is_written
    {
      "components/modal/_base.html.erb" => "components/modal/base",
      "modal/with-form" => "components/modal/with_form",
      "pages/dashboard" => "pages/dashboard",
      "f.text_field" => "form_builder/text_field",
      "btn-primary" => "classes/btn-primary",
      "color-primary-500" => "tokens/color-primary-500",
      "icon" => "helpers/icon",
      "icons/star" => "icons/star"
    }.each { |name, id| assert_equal id, library.find(name).entry&.id, name }
  end

  def test_find_gives_choices_and_suggestions
    assert_includes library.find("modal").matches.map(&:id), "components/modal/base"
    assert_nil library.find("modal").entry
    assert_includes library.find("modl").suggestions.map(&:id), "components/modal/base"
    assert_empty library.find("").matches
  end

  def test_helpers_are_the_public_ones
    library = library()
    own = [Railsui::ThemeHelper, Railsui::MetaTagsHelper].flat_map { |helper| helper.public_instance_methods(false) }

    assert_equal [*own, :icon].map(&:to_s).sort, library.entries("helpers").map(&:name).sort
    library.entries("form_builder").each do |entry|
      assert_includes Railsui::FormBuilder.public_instance_methods(false), entry.name.to_sym
    end
  end

  def test_helpers_of_other_gems_only_when_the_app_has_them
    refute library.entries("helpers").any? { |entry| entry.name == "railsui_chart" }

    folder = @root.join("railsui_charts")
    write "railsui_charts/lib/railsui_charts/chart_helper.rb", <<~RUBY
      module RailsuiCharts
        module ChartHelper
          # Draws a chart
          def railsui_chart(data, type: :line,
                            colors: %w(red), **options)
            data
          end

          def shared_scale
          end

          private

          def railsui_secret
          end
        end
      end
    RUBY
    library = library("hound", gems: {"railsui_charts" => folder.to_s})
    found = library.entries("helpers").select { |entry| entry.path.to_s.include?("railsui_charts") }

    assert_equal ["railsui_chart"], found.map(&:name)
    assert_equal "(data, type: :line, colors: %w(red), **options)", found.first.note
    assert found.first.source.start_with?("# Draws a chart\ndef railsui_chart(")
  end

  def test_stimulus_controllers_the_app_registers
    write "app/javascript/controllers/railsui/index.js", %(application.register("railsui-modal", RailsuiModal))
    write "config/importmap.rb", %(pin "railsui-stimulus", to: "https://unpkg.com/railsui-stimulus@1.3.0/dist/x.js")

    assert_includes library.find("railsui-modal").entry.source, "railsui-stimulus@1.3.0/src/railsui_modal.js"
    assert_nil library.find("railsui-tabs").entry

    write "node_modules/railsui-stimulus/src/railsui_modal.js", "// local copy"
    assert_equal "// local copy", library.find("railsui-modal").entry.source
  end

  def test_knows_which_controllers_are_missing
    snippets = library.snippets(library.find("flash/dynamic").entry)
    assert_equal ["alert"], library.missing_controllers(snippets)

    write "app/javascript/controllers/alert_controller.js", ""
    assert_empty library.missing_controllers(snippets)
  end

  def test_colors_come_from_the_app
    theme = @root.join("app/assets/stylesheets/railsui/theme.css")
    theme.write(theme.read.sub(/--color-primary-500: [^;]+;/, "--color-primary-500: #ff0000;"))

    assert_equal "#ff0000", library.find("color-primary-500").entry.note
  end

  def test_valid_erb
    assert library.valid_erb?("<% if true %>a<% end %>")
    refute library.valid_erb?("a<% end %>")
  end

  private

  def library(kit = "hound", **options) = Railsui::Library.new(root: @root, theme: kit, **options)

  def write(file, text)
    path = @root.join(file)
    path.dirname.mkpath
    path.write(text)
  end

  def install(kit)
    folder = @root.join("app/assets/stylesheets/railsui")
    FileUtils.rm_rf(folder)
    FileUtils.mkdir_p(folder.dirname)
    FileUtils.cp_r(TEMPLATES.join(kit, "stylesheets/railsui"), folder)
  end
end
