# Changelog

Notes start at 3.5.0. For older versions, see the
[releases](https://github.com/getrailsui/railsui/releases).

## [Unreleased]

### Fixed

- `rails railsui:install` finishes on a machine that doesn't have the `mcp` gem yet.
  It used to stop at `bundle install`, so the migrations didn't run and the MCP server
  wasn't added to `.mcp.json` and `.cursor/mcp.json`.

## [3.11.1] - 2027-01-01

### Fixed

- The MCP server's search, show, theme and plan tools now say they change nothing
  (`destructiveHint: false`). Without it, agents treated them as destructive and
  could ask before every call.

## [3.11.0] - 2027-01-01

### Added

- An MCP server for coding agents, `bin/rails railsui:mcp`. Agents in Claude Code,
  Cursor, Codex and others can search Rails UI, read the source, see the kit's colors
  and classes, and add a page or example with the partials, images and controllers it
  needs. The installer adds the `mcp` gem to the development group and sets the
  server up for Claude Code and Cursor; `rails g railsui:update` does the same in apps
  with the instructions for coding agents, and leaves a `railsui` server you set up
  yourself alone. `rails g railsui:install --no-agents` leaves it out.
- `rails g railsui:add NAME` copies a page, partial, layout, example or Stimulus
  controller into the app with what it needs. Kit pages get their route back. Use
  `--to` to copy into your own views, and `--pretend` to see the plan first.

## [3.10.1] - 2026-12-30

### Added

- The rules, the skill and `llms.txt` from `rails g railsui:ai` point coding agents
  to the ready-made emails, so a new email starts from one of them.

## [3.10.0] - 2026-12-29

### Added

- A new email system. `rails g railsui:emails` (run by the installer) adds 23
  ready-made emails for accounts, billing, notifications and announcements, with
  plain-text versions, previews at `/rails/mailers/railsui_mailer` and a test
  that renders each one. They use
  tables and inline styles so they hold up in Gmail and Outlook on Windows, stack
  on phones, and have a dark mode for Apple Mail, iOS Mail and Outlook.com. Every
  email has a preheader, and buttons are fully clickable in Outlook.
- `config/railsui/email.yml` sets the emails' colours for light and dark mode,
  fonts, corner radius, logo and footer. The installer fills it in from the theme.
  Its `style` setting frames every email one of three ways: `card` (a bordered
  card on a tinted page), `flush` (no card, like a personal note) or `banner` (a
  band of the brand colour behind the logo). Hound uses card, Shepherd banner
  and Corgie flush.
- `email_*` helpers for building your own emails, available in every mailer:
  headings, text, buttons, callouts, one-time codes, label and value rows, line
  items with totals, columns, stats, lists, a usage bar, quotes, images, dividers
  and a fallback link. Use the layout with `layout "railsui/email"`.
- Themed views for Devise's five emails when the app uses Devise, and for the
  password reset email from `rails generate authentication`.
- Mailers > Templates in the Rails UI docs shows every email as the app renders
  it. Mailers > Components shows each helper on its own, drawn with your
  `email.yml`, with its code and options.

### Changed

- `rails g railsui:update` no longer overwrites the mailer layout and sample
  emails, which now belong to the app. Apps installed before can switch with
  `rails g railsui:emails`; it replaces `app/mailers/railsui_mailer.rb`, its
  views, and the generated mailer test for the old sample emails. Templates
  that use `email_action`, `email_callout` and `spacer` keep working.
- `rails railsui:list mailers` lists the ready-made emails.

### Removed

- The per-theme `rui/railsui_mailer` layout and the minimal, promotion and
  transactional samples, replaced by the email system.

## [3.9.0] - 2026-12-29

### Added

- `rails g railsui:ai` also writes a skill for Claude Code and Cursor. It gives
  the steps to build a screen: start from the closest kit page, add components,
  use the app's data, then check the classes and colors.

## [3.8.0] - 2026-12-29

### Added

- `rails g railsui:ai` adds rules for Cursor and Claude Code, a section in
  `AGENTS.md`, and an index of your app kit in `llms.txt`.
- `rails railsui:list` and `rails railsui:show` find and print the source of
  components, pages, Stimulus controllers, helpers, icons, colors and classes.
  The instructions tell coding agents to use them.

### Fixed

- Buttons and form fields had no styles in pages that use the default layout of a new
  app. The installer now links `tailwind` in `app/views/layouts/application.html.erb`,
  before the other stylesheets. In an existing app, add this line above them:
  `<%= stylesheet_link_tag "tailwind", "data-turbo-track": "reload" %>`.
- The installer stopped partway on Rails 7 when `image_processing` was not installed yet.
- The Rails UI pages raised `AssetNotPrecompiledError` in Rails 7 apps that use Sprockets
  and importmap. Installing or updating now adds `app/assets/builds` to
  `app/assets/config/manifest.js`.
- New apps started with three failing tests, because the generated mailer tests looked
  for text that the sample emails don't have. In an existing app, replace
  `assert_match "Hi", mail.body.encoded` in `test/mailers/railsui_mailer_test.rb` with
  `assert_predicate mail.body.encoded, :present?`. Before Rails 7.2, also add
  `config.action_mailer.default_url_options = { host: "www.example.com" }` to
  `config/environments/test.rb`.

## [3.7.0] - 2026-12-26

### Changed

- New installs use `railsui-stimulus` 1.3.0. Its dropdowns, modals, tabs, tooltips
  and comboboxes work from the keyboard and with screen readers, and modals no
  longer need Tailwind to generate `bg-black/80` for their backdrop. Installs that
  use a JavaScript bundler already get 1.3.0 from npm. Importmap pins already in
  `config/importmap.rb` are not changed. To upgrade, set the pin to
  `https://unpkg.com/railsui-stimulus@1.3.0/dist/railsui-stimulus.module.js`.
  Two behaviours changed: the date range picker's `input` target now receives
  dates as `2026-12-26,2027-01-02`, and select all skips disabled checkboxes.

## [3.6.0] - 2026-12-18

### Added

- Instructions for coding agents such as Claude Code and Cursor. The installer adds
  a section to `AGENTS.md` with the classes, form builder and examples of the
  installed app kit, and has `CLAUDE.md` import it. Existing apps can run
  `rails g railsui:agents`. Install with `rails g railsui:install --no-agents` to leave it out.

### Fixed

- Turning off a `switch_field` was not saved, because the form sent nothing for it.
  It now sends `0`, like `check_box`. If your app treats a missing value as off,
  pass `include_hidden: false` to keep that.
- Running the installer a second time broke the app, because it added the
  `/railsui` route twice. If this happened to you, remove one of them from
  `config/routes.rb`.
- The installer crashed when its question could not be answered, such as in CI or
  when run by a coding agent. It now explains how to continue.
- Installing with `--build` crashed in apps that also have `config/importmap.rb`.
- `rails railsui:migrate_to_tailwindcss_rails` has the same fix for questions that
  nobody can answer. Set `RAILSUI_SKIP_WARNINGS=1` to continue without being asked.

## [3.5.0] - 2026-12-18

### Changed

- The gem is now under the MIT License. Earlier versions keep the license they
  shipped with.
- Switching themes takes about half the time, because the CSS is built once.
- New importmap installs load `railsui-stimulus` as one file instead of 30. Pins
  already in `config/importmap.rb` are not changed. To get the single file, set
  the pin to
  `https://unpkg.com/railsui-stimulus@1.2.0/dist/railsui-stimulus.module.js`.
- The settings, pages and routes screens no longer load Tailwind compilers in the
  browser.
- Smaller theme images. The packaged gem goes from 26 MB to 20 MB.
- Requires Ruby 3.1 or newer, which the code already needed.
- Updated gem, npm and CDN dependencies, including Rails 8.1 and Tailwind 4.3 in
  development.

### Fixed

- Apps with an `ActionController::API` controller could crash on boot.
- The installer detects Bun's text lockfile (`bun.lock`) and builds with the
  app's package manager.
- Docs controls that did nothing: the mobile menu, the scroll to top button, the
  launcher's Pages link, and demos that use a theme's own controllers.
- Snippets in the docs use the real controller names, such as
  `railsui-modal#open`.
- Docs pages that a theme does not have redirect with a message instead of
  crashing.
- An invalid support email in the settings form shows a message instead of
  crashing.
- Menus on shepherd's About and Bookings pages close when you click outside them.
- corgie no longer loads highlight.js and sanitize-html as about 260 files.
- Random demo avatars sometimes pointed to a photo that does not exist.

### Updating

Theme pages are copied into your app, so they only change when you run
`rails generate railsui:update`. Commit first: it replaces the theme files,
including colors you changed, and deletes files you added to `app/views/rui`.
