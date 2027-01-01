# frozen_string_literal: true

require "test_helper"
require "open3"
require "json"
require_relative "test_lookup_command"

# Starts `bin/rails railsui:mcp` the way a coding agent does and talks to it
# over stdio. Every line on stdout has to be a JSON-RPC message, or the agent
# drops the connection, so the test reads stdout strictly.
class TestMcpServer < TestLookupCommand
  undef_method(*TestLookupCommand.public_instance_methods(false).grep(/\Atest_/))

  def test_lists_the_tools
    replies = talk({method: "tools/list"})

    names = replies.last.dig("result", "tools").map { |tool| tool["name"] }
    assert_equal %w[railsui_search railsui_show railsui_theme railsui_plan_add railsui_add], names
  end

  # A client treats a tool without destructiveHint as destructive, and may
  # ask before each call, so only railsui_add may say it is
  def test_only_railsui_add_can_change_files
    tools = talk({method: "tools/list"}).last.dig("result", "tools").to_h { |tool| [tool["name"], tool["annotations"]] }

    tools.except("railsui_add").each do |name, hints|
      assert_equal true, hints["readOnlyHint"], name
      assert_equal false, hints["destructiveHint"], name
    end
    assert_equal false, tools["railsui_add"]["readOnlyHint"]
    assert_equal true, tools["railsui_add"]["destructiveHint"]
  end

  def test_tells_the_agent_which_kit_the_app_uses
    init = talk.first

    assert_equal "railsui", init.dig("result", "serverInfo", "name")
    assert_includes init.dig("result", "instructions"), "Hound app kit"
  end

  def test_search
    overview = text_of(call("railsui_search"))
    assert_match(/^components \(\d+\)/, overview)

    icons = text_of(call("railsui_search", query: "arrow", type: "icons"))
    assert_includes icons, "icons/arrow-left"
    refute_includes icons, "icons/star"

    assert_includes text_of(call("railsui_search", query: "zzzz-nothing")), "Nothing found"
  end

  def test_show
    reply = call("railsui_show", name: "btn-primary")
    refute reply.dig("result", "isError")
    assert_includes text_of(reply), ".btn-primary"

    erb = text_of(call("railsui_show", name: "components/modal/base", format: "html"))
    assert_includes erb, "=== components/modal/base"
    assert_includes erb, "| html ==="

    missing = call("railsui_show", name: "zzzz-nothing")
    assert missing.dig("result", "isError")
  end

  def test_theme
    text = text_of(call("railsui_theme"))

    assert_includes text, "Hound app kit"
    assert_includes text, "btn-primary"
  end

  def test_plans_then_adds
    plan = text_of(call("railsui_plan_add", name: "pages/pricing"))
    assert_includes plan, "create app/views/rui/pages/pricing.html.erb"
    refute @app.join("app/views/rui/pages/pricing.html.erb").exist?

    reply = call("railsui_add", name: "components/modal/base")
    refute reply.dig("result", "isError"), text_of(reply)
    assert_includes text_of(reply), "Done."
    assert @app.join("app/views/components/_modal_base.html.erb").exist?

    reply = call("railsui_add", name: "components/modal")
    assert reply.dig("result", "isError")
  end

  def test_rules_and_prompt
    rules = talk({method: "resources/read", params: {uri: "railsui://rules"}}).last
    assert_includes rules.dig("result", "contents", 0, "text"), "Rails UI (hound app kit)"

    prompt = talk({method: "prompts/get", params: {name: "build_screen", arguments: {request: "a projects index"}}}).last
    assert_includes prompt.dig("result", "messages", 0, "content", "text"), "Build this: a projects index"
  end

  def test_stdout_holds_only_json
    _, stdout, = run_server([{jsonrpc: "2.0", id: 1, method: "initialize", params: init_params}])

    stdout.each_line { |line| JSON.parse(line) }
  end

  private

  def call(name, **arguments)
    talk({method: "tools/call", params: {name: name, arguments: arguments}}).last
  end

  def text_of(reply) = reply.dig("result", "content", 0, "text")

  def init_params
    {protocolVersion: "2025-06-18", capabilities: {}, clientInfo: {name: "test", version: "1"}}
  end

  # The handshake, then each request, as one session
  def talk(*requests)
    messages = [
      {jsonrpc: "2.0", id: 0, method: "initialize", params: init_params},
      {jsonrpc: "2.0", method: "notifications/initialized"},
      *requests.each_with_index.map { |request, index| {jsonrpc: "2.0", id: index + 1, **request} }
    ]
    status, stdout, stderr = run_server(messages)
    assert_predicate status, :success?, stderr

    stdout.each_line.map { |line| JSON.parse(line) }.select { |reply| reply.key?("id") }
  end

  def run_server(messages)
    input = messages.map(&:to_json).join("\n") + "\n"
    stdout, stderr, status = Open3.capture3(RbConfig.ruby, "-I#{ROOT.join("lib")}", "bin/rails", "railsui:mcp", stdin_data: input, chdir: @app.to_s)
    [status, stdout, stderr]
  end
end
