Release notes
=============

## 4.0.1 - 2026-12-15

Bugfix release that restores plugin patch loading when Redmine runs with code
reloading disabled, and adds automated testing, CI/CD and documentation.

### Fixed

- **Plugin patches now load on first boot.** `init.rb` previously registered its
  patch `include` statements inside a nested `Rails.configuration.to_prepare`
  callback. Redmine already runs plugin initializers inside a `to_prepare`
  cycle, so with `config.enable_reloading = false` (test and production) the
  nested callback never executed and `AdvancedRoadmap::VersionPatch` was not
  applied. Version pages then raised
  `NoMethodError: undefined method 'estimated_speed' for an instance of Version`.
  The patches are now applied directly during the plugin initializer, keeping
  the existing idempotency guards.
- Version pages, roadmap pages and milestone pages render correctly without
  requiring a reload cycle.

### Added

- **Plugin test suite** using Redmine's plugin test layout:
  - `test/unit/advanced_roadmap_models_test.rb` — version patch availability,
    calculation methods, parallel factor, totals, milestone validations and
    status badges.
  - `test/integration/advanced_roadmap_views_test.rb` — version page regression,
    roadmap page rendering, milestone JSON and CSV endpoints.
  - 12 tests, 51 assertions.
- **GitHub Actions CI/CD workflow** (`.github/workflows/ci-cd.yml`):
  - Static validation of Ruby syntax and locale YAML files.
  - Plugin test matrix for Redmine 7.0.4 / Ruby 3.3, Redmine 6.1.7 / Ruby 3.3
    and Redmine 5.1.13 / Ruby 3.2 against SQLite.
  - Tag-based release packaging and GitHub release publication on `v*` tags.
- **Professional README** covering features, compatibility, requirements,
  installation, configuration, permissions, usage, API/CSV exports, testing,
  CI/CD and troubleshooting. The existing screenshot remains referenced.
- `RELEASE_NOTES.md` for release history.

### Changed

- Plugin version bumped from `4.0.0` to `4.0.1` in `init.rb` and the README
  version badge.
- README no longer claims zero C-library dependencies; client-side SVG charts
  are documented alongside the plugin's declared RMagick/Gruff dependency.
