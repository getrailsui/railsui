# frozen_string_literal: true

require "test_helper"

class TestInstaller < Minitest::Test
  KIT = Railsui::Engine.root.join("lib/generators/railsui/install/templates/themes/hound")

  def setup
    @root = Rails.root
    @config = Railsui.config
    clean
    write "config/routes.rb", "Rails.application.routes.draw do\n  namespace :rui do\n    get \"about\", to: \"pages#about\"\n  end\nend\n"
    write "app/javascript/controllers/railsui/index.js", "import { application } from \"controllers/application\"\n"
    Railsui::Configuration.new(theme: "hound", pages: %w[about]).save(skip_build: true)
  end

  def teardown
    clean
    Railsui.config = @config
  end

  def test_plans_a_page_with_everything_it_needs_and_writes_nothing
    plan = installer.plan("pages/pricing")
    targets = plan.copies.map { |copy| copy.to.relative_path_from(@root).to_s }

    assert_includes targets, "app/views/rui/pages/pricing.html.erb"
    assert_includes targets, "app/views/layouts/rui/railsui.html.erb"
    assert targets.any? { |path| path.start_with?("app/views/rui/shared/_") }, "partials"
    assert targets.any? { |path| path.start_with?("app/assets/images/railsui/") }, "images"
    assert plan.copies.all? { |copy| copy.status == :create }

    edits = plan.edits.map { |edit| edit[:description] }.join("\n")
    assert_includes edits, "config/railsui.yml: add pricing to pages"
    assert_includes edits, "config/routes.rb"

    refute @root.join("app/views/rui/pages/pricing.html.erb").exist?
  end

  def test_adds_a_page_with_its_route_config_and_controllers
    installer.apply(installer.plan("pages/pricing"))

    assert @root.join("app/views/rui/pages/pricing.html.erb").exist?
    assert_includes @root.join("config/routes.rb").read, %(    get "pricing", to: "pages#pricing"\n)
    assert_includes Railsui::Configuration.load!.pages, "pricing"
    index = @root.join("app/javascript/controllers/railsui/index.js").read
    assert_includes index, %(import NavController from "controllers/railsui/nav_controller"\napplication.register("nav", NavController))

    again = installer.plan("pages/pricing")
    assert again.copies.all? { |copy| copy.status == :identical }
    assert_empty again.edits
  end

  def test_keeps_changed_files_unless_told_to_replace_them
    write "app/views/rui/pages/pricing.html.erb", "mine"
    plan = installer.plan("pages/pricing")
    assert_equal ["app/views/rui/pages/pricing.html.erb"], plan.conflicts.map { |copy| copy.to.relative_path_from(@root).to_s }

    error = assert_raises(Railsui::Installer::Error) { installer.apply(plan) }
    assert_includes error.message, "pricing.html.erb"
    assert_equal "mine", @root.join("app/views/rui/pages/pricing.html.erb").read
    refute @root.join("app/views/layouts/rui/railsui.html.erb").exist?, "changes nothing"

    installer.apply(plan, overwrite: true)
    assert_equal KIT.join("views/rui/pages/pricing.html.erb").read, @root.join("app/views/rui/pages/pricing.html.erb").read
  end

  def test_copies_a_page_into_the_apps_own_views
    plan = installer.plan("pages/dashboard", to: "app/views/admin/home.html.erb")

    assert_equal "app/views/admin/home.html.erb", plan.copies.first.to.relative_path_from(@root).to_s
    assert plan.edits.none? { |edit| edit[:description].match?(/railsui.yml|routes.rb/) }
    assert_equal plan.edits.uniq { |edit| edit[:description] }.size, plan.edits.size
    assert plan.notes.any? { |note| note.include?(%(layout "rui/railsui_admin")) }
  end

  def test_turns_an_example_into_a_partial
    plan = installer.apply(installer.plan("components/modal/base"))

    partial = @root.join("app/views/components/_modal_base.html.erb")
    assert partial.exist?
    assert_includes partial.read, "railsui-modal"
    assert plan.notes.any? { |note| note.include?(%(render "components/modal_base")) }
  end

  def test_explains_names_it_cannot_add
    error = assert_raises(Railsui::Installer::Error) { installer.plan("components/modal") }
    assert_includes error.message, "components/modal/base"

    error = assert_raises(Railsui::Installer::Error) { installer.plan("pages/pricng") }
    assert_includes error.message, "pages/pricing"

    error = assert_raises(Railsui::Installer::Error) { installer.plan("icons/star") }
    assert_includes error.message, "can't be added"
  end

  def test_only_adds_inside_the_apps_views
    ["/tmp/outside.html.erb", "../outside.html.erb", "app/views/../../config/routes.rb", "config/routes.rb"].each do |to|
      error = assert_raises(Railsui::Installer::Error, to) { installer.plan("components/modal/base", to: to) }
      assert_match(/inside the app|outside app\/views/, error.message)
    end

    write "app/views/admin/.keep", ""
    error = assert_raises(Railsui::Installer::Error) { installer.plan("pages/dashboard", to: "app/views/admin") }
    assert_includes error.message, "is a folder"
  end

  def test_leaves_a_routes_file_it_cannot_place_the_route_in_to_the_person
    write "config/routes.rb", "Rails.application.routes.draw do |map| # custom\nend\n"
    plan = installer.plan("pages/pricing")
    assert plan.edits.any? { |edit| edit[:description].include?("routes.rb") }, "a draw line with arguments still works"

    write "config/routes.rb", "MyApp::Application.routes.draw do\nend\n"
    plan = installer.plan("pages/pricing")
    assert plan.edits.none? { |edit| edit[:description].include?("routes.rb") }
    assert plan.notes.any? { |note| note.include?(%(get "pricing", to: "pages#pricing")) }
  end

  def test_says_what_it_wrote_when_adding_stops_partway
    plan = installer.plan("pages/pricing")
    plan.edits.unshift({description: "a failing edit", apply: -> { raise Errno::EACCES, "routes.rb" }})

    error = assert_raises(Railsui::Installer::Error) { installer.apply(plan) }
    assert_includes error.message, "stopped"
    assert_includes error.message, "app/views/rui/pages/pricing.html.erb"
  end

  private

  def installer = Railsui::Installer.new(library: Railsui::Library.new(root: @root, theme: "hound"), root: @root)

  def clean = %w[app config].each { |folder| FileUtils.rm_rf(@root.join(folder)) }

  def write(file, text)
    path = @root.join(file)
    path.dirname.mkpath
    path.write(text)
  end
end
