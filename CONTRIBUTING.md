# Contributing to Rails UI

Rails UI is a design system for Rails apps. Contributions are welcome, and this guide
explains how a change gets from an idea into a release.

## Before you start

- **Bugs.** Open an [issue](https://github.com/getrailsui/railsui/issues) with the Rails
  version, the build mode (`build` or `nobuild`), the app kit and the steps to reproduce it.
- **New components, tokens or patterns.** Start a
  [discussion](https://github.com/getrailsui/railsui/discussions) first. Describe the
  problem it solves and where you'd use it. Agreeing on the need before anyone writes
  code saves everyone time.
- **Small fixes**, like typos, docs and obvious bugs, can go straight to a pull request.

## What makes a good addition

Rails UI decides what exists so apps built on it stay consistent. A new piece should:

- Solve a problem more than one app has, not one app's edge case.
- Reuse the existing tokens, components and form builder before adding new ones.
- Work by keyboard, meet WCAG AA contrast and work in light and dark mode.
- Work in both build modes, importmap (`nobuild`) and JS bundler (`build`).

## Making the change

```bash
bundle install
yarn install
bundle exec rake        # runs the tests and Standard
```

- Keep each pull request to one change.
- Add or update tests in `test/` for anything that behaves differently.
- Add a line under `## [Unreleased]` in [CHANGELOG.md](CHANGELOG.md).
- If the change affects how apps are built with coding agents, update the agent
  instructions the installer writes, so agents learn the new pattern too.

## AI-generated code

You're welcome to use coding agents. The same bar applies: read every line, run the
tests and check the result in a browser. A pull request that adds one-off styles
instead of existing components will be asked to use the system.

## Review and releases

Andy Leverenz reviews every pull request and decides what is merged. Rails UI follows
[semantic versioning](https://semver.org): breaking changes wait for a major version
and come with notes in the [migration guide](guides/MIGRATION_GUIDE.md).

## License

By contributing, you agree that your contribution is licensed under the
[MIT License](LICENSE.md). Rails UI Pro is a separate product and isn't covered here.
