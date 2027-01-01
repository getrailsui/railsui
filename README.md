![Rails UI Docs](https://f001.backblazeb2.com/file/railsui/docs/rui-docs-header.png)

# Rails UI

The product UI system for Rails SaaS builders. Complete app kits and the Rails-native components behind them, in clean ERB and Tailwind, so you ship a finished product instead of a blank page.

### Links

- [Installation](#installation)
- [Configuration](guides/CONFIGURATION.md)
- [Migration guide](guides/MIGRATION_GUIDE.md)
- [Extended documentation](https://railsui.com/docs)
- [FAQs](#frequently-asked-questions)
- [Discussions](https://github.com/getrailsui/railsui/discussions)
- [Contributing](CONTRIBUTING.md)
- [Updates](https://railsui.com/blog)
- [Website](https://railsui.com)
- [Follow on X](https://x.com/railsui_)
- [Migrating from v2](https://railsui.com/docs/updates)

## Installation

Rails UI v3.3+ now works with **both importmap (nobuild) and JS bundler (build) setups**. It uses the `tailwindcss-rails` gem for CSS in both modes so no separate Tailwind installation needed.

### Requirements

- **Rails**: 7.0 or higher
- **CSS**: ✅ Automatically handled via `tailwindcss-rails` gem (included)
- **JS (build mode)**: Node.js, package manager (yarn/npm/pnpm/bun), and jsbundling-rails
- **JS (nobuild mode)**: Nothing extra needed!

### Intalling Rails UI on new applications

#### With importmaps (nobuild) - default

```bash
# Create app (Rails 8 defaults to importmap)
rails new myapp
cd myapp

# Install Rails UI
bundle add railsui
rails railsui:install

# Start server
bin/dev
```

**When to use:** Zero build step, no Node.js required, fast refresh.

#### With JS Bundler (build mode)

```bash
# Create app with JS bundler
rails new myapp -j [bun|esbuild|rollup|webpack]
cd myapp

# Install Rails UI with --build flag
bundle add railsui
rails railsui:install --build

# Start server
bin/dev
```

**When to use:** TypeScript, advanced JS tooling, or complex dependencies.

**Note:** When you run `rails new myapp -j esbuild` (or other bundler), you may see build errors about missing packages. This is expected - the initial build runs before dependencies are installed. These errors are harmless and will be resolved when Rails UI installs the required packages.

> [!IMPORTANT]
> Don't use `-c tailwind` when creating your app like in previous versions of the gem - Rails UI handles Tailwind CSS automatically now using the tailwindcss-rails gem.


### Installing Rails UI on existing applications

#### Importmaps (nobuild)

```bash
bundle add railsui
rails railsui:install
```

#### Apps with a JS Bundler (esbuild, webpack, bun, rollup)

```bash
bundle add railsui
rails railsui:install --build
```

#### Apps without any JavaScript setup

**Importmap:**
```bash
bundle add railsui
rails railsui:install
```

**JS Bundler:**
```bash
# First install jsbundling-rails
bundle add jsbundling-rails
rails javascript:install:[bun|esbuild|rollup|webpack]
# Note: You may see build errors - this is expected and harmless

# Then install Rails UI
bundle add railsui
rails railsui:install --build
```

### Migration scenarios

If you use an older version of Rails UI or have cssbundling-rails gem configured you can move to the new version with our built in migration task.

#### Migrating from cssbundling-rails

If your app uses `cssbundling-rails` for Tailwind (installed with `rails new myapp -c tailwind`):

```bash
# Install Rails UI first
bundle add railsui
rails railsui:install

# Then migrate to tailwindcss-rails
rails railsui:migrate_to_tailwindcss_rails
```

This removes Tailwind from package.json and switches to the faster `tailwindcss-rails` gem.

#### Migrating from importmaps to JS Bundler

If your existing app uses importmap and you want to switch to a JS bundler for Rails UI:

```bash
# First install jsbundling-rails
bundle add jsbundling-rails
rails javascript:install:[bun|esbuild|rollup|webpack]

# Then install Rails UI with --build flag
bundle add railsui
rails railsui:install --build
```

> [!IMPORTANT]
> You'll need to manually migrate your existing JavaScript imports from importmap format to bundler format. Rails UI will handle its own imports, but your app's custom JavaScript may need adjustments. Consider removing `config/importmap.rb` if you're fully migrating to the bundler.

#### Switching between build modes

You can change modes after installation by editing `config/railsui.yml`:

```yaml
build_mode: nobuild  # or "build"
```

Then run the appropriate setup:
`rails generate railsui:update`

### Installation Warnings

Rails UI detects your setup and tries to provide helpful guidance:

- ⚠️ **cssbundling-rails detected** → Suggests migration task
- ⚠️ **Missing jsbundling-rails** (with --build flag) → Shows setup instructions
- ℹ️ **Configuration conflicts** → Provides recommendations

Skip warnings: `RAILSUI_SKIP_WARNINGS=1 rails railsui:install`

## Running Your App

After installing Rails UI, start your server:

```bash
bin/dev
```

Then visit `localhost:3000/railsui` to access the configuration screen and customize your install.

### What `bin/dev` does

- **nobuild mode**: Runs Rails server + Tailwind CSS watcher
- **build mode**: Runs Rails server + Tailwind CSS watcher + JS bundler watcher

Both modes use the same `rails tailwindcss:watch` command for CSS.

## Configuration

Rails UI is configured via `config/railsui.yml` or the admin UI at `/railsui`. The easiest way to configure Rails UI is to visit `localhost:3000/railsui` and follow the prompts.

### Quick Configuration

After installation, visit `localhost:3000/railsui` to configure:
- Application name and support email
- Theme selection
- Preview enabled pages for your theme
- Preview your theme.css file found in `app/assets/stylesheets/railsui/theme.css`

### Configuration Files

- **`config/railsui.yml`** - Main configuration
- **`app/assets/stylesheets/railsui/theme.css`** - Color palette customization and Tailwind CSS configuration.
- **`config/railsui/email.yml`** - Colours, fonts, logo and footer for emails.

## Emails

Rails UI adds 23 ready-made emails, for accounts, billing, notifications and announcements, built to hold up in Gmail, Outlook, Apple Mail and on phones, with a dark mode. The installer adds them; in an app installed before, run:

```bash
bin/rails generate railsui:emails
```

Preview them at `/rails/mailers/railsui_mailer`, and send one with its data as params:

```ruby
RailsuiMailer.with(to: user.email, name: user.first_name, url: edit_password_url(token), expires_in: "2 hours")
  .password_reset.deliver_later
```

Build your own with `layout "railsui/email"` and the `email_*` helpers (`email_button`, `email_callout`, `email_line_items`, `email_columns` and more), which every mailer can use. When the app uses Devise, its emails are themed too. See **Mailers** in the Rails UI docs at `/railsui` for every template and component.

**📚 For detailed configuration options, read the [configuration guide](CONFIGURATION.md)**

### Important Notes

Each app kit comes with pages in `app/views/rui` that are treated as read-only. Updating your configuration will overwrite these files. To customize pages, copy them to your app:

```bash
cp app/views/rui/pages/dashboard.html.erb app/views/pages/dashboard.html.erb
```

## App kits

App kits are the core of Rails UI: complete product surfaces for a kind of SaaS, combining real screens, UI components, assets, JavaScript, and color palettes. Pick the app kit closest to what you are building, keep the screens that fit, and customize the rest.

> Note: on railsui.com these are called app kits. Inside the gem and its config they are still referred to as themes (for example `Railsui.config.theme` and `app/assets/stylesheets/railsui/theme.css`), so you will see both terms.

App kits serve as a starting point for your app, with reusable components extracted for flexibility. These components are ready for use inside your application when you install Rails UI.

### Pages

A page is a professionaly designed starting point. They are completely optional to use and can save a lot of time if your app uses similar layouts and patterns.

Pages are located in the `app/views/rui` directory and are considered read-only. If you want to keep your changes after modifying your Rails UI configuration and saving changes, you'll need to copy the files to your application in another view directory.

More pages will be added over time.

### Included assets

Each app kit comes with a collection of assets to help you get started. Much of these are placeholders and are not meant to be used in production. We strive to still create realistic examples for you to use as a starting point.

### UI components

After installing Rails UI and choosing an app kit you'll find a collection of components and best practices for real-world applications at your disposal.

### Color

Each app kit comes with a custom color palette built on top of the default Tailwind CSS v4 color palette you can customize in `app/assets/stylesheets/railsui/theme.css`.

### Icons

Bundled with Rails UI is a gem called [railsui_icon](https://github.com/getrailsui/railsui_icon). This gem includes a collection of icons that are used in all app kits. Right now it's based soley on [heroicons](https://heroicons.com) and will be expanded to include more icons in the future.

### JavaScript

All Rails UI components are built on top of Stimulus.js. An app kit includes custom Stimulus controllers and our own JavaScript library called [railsui-stimulus](https://github.com/getrailsui/railsui-stimulus) which is just an extraction of components we find ourselves using in our own apps and between app kits.

### Charts

[Rails UI Charts](https://github.com/getrailsui/railsui_charts) is a separate open source gem with chart helpers for Rails. See the [live demo](https://railsui.com/charts).

```bash
bundle add railsui_charts
rails generate railsui_charts:install
```

## Coding agents

Bring your own coding agent, such as Claude Code or Cursor. Rails UI gives it the
instructions and the source to copy from. It doesn't include an AI, and there is no API
key or account to connect. Open your agent in your app and ask for what you want, such as
"Add a New project button that opens a modal with a form."

The installer adds a section to your app's `AGENTS.md` that tells coding agents how
to build screens with your app kit. To also add rules for Cursor and Claude Code, run:

```bash
bin/rails g railsui:ai
```

It works in new and existing apps. It writes these files:

- `AGENTS.md`: the rules and classes of your app kit, for any agent
- `.cursor/rules/railsui.mdc`: rules for Cursor
- `.claude/rules/railsui.md`: rules for Claude Code
- `.claude/skills/railsui/SKILL.md`: the steps to build a screen from a kit page, for Claude
  Code and Cursor
- `llms.txt`: an index of the components, pages, colors, controllers and helpers you have

Commit them, so that your whole team gets the same rules. `llms.txt` is in the root of
your app and not in `public`, so it is not on your website.

Your own text is safe. Only the part between the `railsui` markers is replaced. Run the
command again after you update the gem or add Rails UI Tables or Charts. When you change
app kits, the files update on their own.

### Look up source

The rules tell agents to use two commands. You can use them too.

```bash
bin/rails railsui:list                  # what there is
bin/rails railsui:list components       # one type
bin/rails railsui:list modal            # search by name
bin/rails railsui:list icons arrow      # search one type

bin/rails railsui:show modal/base       # a component
bin/rails railsui:show pages/dashboard  # a full page
bin/rails railsui:show railsui-modal    # a Stimulus controller
bin/rails railsui:show btn-primary      # the CSS of a class
bin/rails railsui:show f.text_field     # a form builder method
```

They print the source for your app kit from the gem, and the colors and classes from your
app. When a name fits more than one thing, `show` lists the choices. Add `--format=erb` or
`--format=html` to print one version of a component. There is no server to run, and
they work without a database.

### MCP server

Rails UI includes an [MCP](https://modelcontextprotocol.io) server, so that agents can
search, read and add Rails UI themselves. It runs in your app, reads the gems you have
installed and your own files, writes only when it adds something, and never connects to
anything.

The installer sets it up: it adds the `mcp` gem to the development group and the server
to `.mcp.json` for Claude Code and `.cursor/mcp.json` for Cursor. `rails g railsui:update`
does the same in apps that have the instructions for coding agents, and leaves a `railsui`
server you have set up yourself alone. For Codex, run
`codex mcp add railsui -- bin/rails railsui:mcp`. Install with
`rails g railsui:install --no-agents` to leave out the instructions and the server.

In an app installed before, add it yourself:

```bash
bundle add mcp --group development
bin/rails g railsui:ai
```

The tools:

- `railsui_search` and `railsui_show`: the same as `railsui:list` and `railsui:show`
- `railsui_theme`: your app kit's colors, theme tokens and component classes
- `railsui_plan_add`: what adding a page or example would change, without changing it
- `railsui_add`: adds it, with the partials, images and Stimulus controllers it needs. A
  page also gets its route and its place in `config/railsui.yml`, and a controller its
  line in `app/javascript/controllers/railsui/index.js`. It only adds views inside
  `app/views`, and never replaces a file of yours that differs unless you say so.

### Add a page or example

The add step also works from the command line:

```bash
bin/rails g railsui:add pages/pricing        # restore a kit page, with its route
bin/rails g railsui:add pages/pricing --to app/views/marketing/pricing.html.erb
bin/rails g railsui:add components/modal/base # becomes app/views/components/_modal_base.html.erb
bin/rails g railsui:add pages/pricing --pretend # only show what it would do
```

A page copied with `--to` is yours: updating Rails UI won't change it. The path has to be
in `app/views`. Add `--overwrite`
to replace files that differ from Rails UI.

### Only AGENTS.md

`bin/rails g railsui:agents` writes only `AGENTS.md`, and has `CLAUDE.md` import it. This is
what the installer runs. Install with `rails g railsui:install --no-agents` to leave it out.

## Updates

Run `bundle update railsui` from within your project and it should fetch the most recent version of the gem/engine directly from GitHub.

### Updating the pages in your app

Pages, layouts, styles and Stimulus controllers are copied into your app, so updating the gem does not change them. To get the latest versions, commit your work and then run:

```bash
rails generate railsui:update
git diff
```

This replaces the files in these folders, including any colors you changed in `theme.css`. It also deletes files that you added to `app/views/rui` or `app/javascript/controllers/railsui`, so keep your own files elsewhere. Use the diff to restore the changes of yours that you need.

- `app/views/rui` and `app/views/layouts/rui`
- `app/assets/stylesheets/railsui`
- `app/javascript/controllers/railsui`

### Legacy v2

Version 2 of Rails UI has since been sunset. Unfortunately, there is no upgrade path we can share.

Version 3 was a rewrite of the gem and how Rails UI works to enable better flexibility. Version 3 offers the ability to swap app kits, install on new and existing rails apps, and countless other smaller features. We chose this direction to enable more efficient development in the future and allow folks with existing apps the ability to use Rails UI.

You can find version 2 on a dedicated branch on the GitHub repo. If you're an active user of this version be sure to update your Gemfile with the appropriate branch.

```ruby
gem "railsui", github: "getrailsui/railsui", branch: "v2"
```

### v3+

Version 3 now resides on the main branch accessbile via the main branch and/or rubygems.org.

```ruby
gem "railsui"
```

---

## Frequently Asked Questions

### Which build mode should I choose?

**nobuild mode**: Perfect for simpler apps, prototypes, or if you want zero build complexity. JavaScript loads from CDN via importmap.

**build mode**: Best for production apps with complex JavaScript needs, TypeScript, or when you need full control over bundling.

Both modes are equally capable - choose based on your JavaScript requirements.

### Can I switch modes later?

Yes! Update `config/railsui.yml` and regenerate assets:

```bash
# Edit config/railsui.yml: build_mode: nobuild (or build)
build_mode: [nobuild, build]

# run this command to update assets
rails generate railsui:update
```

For more scenarios see the [migration guide](guides/MIGRATION_GUIDE.md) for instructions.

### Do I need Node.js?

- **nobuild mode**: No Node.js required ✅
- **build mode**: Yes, Node.js and a package manager (yarn/npm/pnpm/bun) required

### Where are the CSS files located?

Rails UI uses tailwindcss-rails v4 defaults:
- **Input files**: [`app/assets/tailwind/application.css`, `app/assets/stylesheets/railsui/*.css`]
- **Output file**: `app/assets/builds/tailwind.css`
- **In layouts**: `stylesheet_link_tag "tailwind"`

Both build and nobuild modes use the same CSS paths. The only difference between modes is JavaScript handling (importmap vs bundler).

### More Questions?

[Read the more FAQs](https://railsui.com/docs/faqs) or [submit an issue](https://github.com/getrailsui/railsui/issues).

## License

Rails UI is available as open source under the terms of the [MIT License](LICENSE.md). Rails UI Pro is a separate product with its own [license](https://railsui.com/license).
