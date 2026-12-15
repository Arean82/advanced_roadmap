# Advanced Roadmap & Milestones for Redmine

[![CI/CD](https://github.com/Arean82/advanced_roadmap/actions/workflows/ci-cd.yml/badge.svg?branch=main)](https://github.com/Arean82/advanced_roadmap/actions/workflows/ci-cd.yml)
[![Plugin version](https://img.shields.io/badge/version-4.0.1-blue.svg)](https://github.com/Arean82/advanced_roadmap)
[![Redmine](https://img.shields.io/badge/Redmine-5.1%20%7C%206.1%20%7C%207.0-informational.svg)](#compatibility)

Advanced Roadmap & Milestones (v4) extends Redmine's Roadmap, Versions, Calendar and issue views with effort forecasting, milestone tracking, risk indicators, CSV/JSON exports and client-side SVG analytics.

It is a modern fork of the original [advanced roadmap](https://redmine.ociotec.com/projects/advanced-roadmap) plugin.

## Screenshot

![Advanced Roadmap screenshot](screenshot.png)

## Features

### Roadmap and version analytics

- **Project and version totals** — estimated hours, spent hours, remaining hours, completion and closed percentages, with estimated due dates.
- **Speed-adjusted estimates** — remaining work is projected using the historical speed ratio derived from solved issues.
- **Parallel effort** — optionally divide remaining effort by a version custom field to model teams working in parallel.
- **Colour-coded speed ratios** — good, normal, bad and very bad thresholds with configurable colours.
- **Milestone filter bar** — filter the roadmap versions on the page by milestone with a single click.
- **Version page overrides** — the Redmine version page shows the plugin's effort metrics and breakdown alongside the standard issue list.

### Milestones and risk analysis

- **Cross-project milestone grouping** — group multiple Redmine versions from one or more projects under a single milestone.
- **Status badges** — `Closed`, `Open`, `Overdue` and `At Risk` indicators derived from milestone dates and projected delivery.
- **Risk warnings** — milestone pages warn when the forecasted delivery date exceeds the milestone due date.
- **Project Settings integration** — manage milestones from the project settings `Milestones` tab.
- **Calendar and issue integrations** — milestones appear in calendars and in issue/project sidebars; issue details expose milestone and remaining hours.

### Visual analytics

- **Client-side SVG donut charts** — effort distribution is drawn in the browser; no external charting service is required.
- **No server-side image generation** — the plugin does not invoke RMagick or Gruff at runtime.

### Exports and API

- **CSV export** — download full milestone metrics and per-version breakdowns from a milestone page.
- **JSON API** — read milestone and version data from `/milestones.json`, `/projects/:project_id/milestones.json` and `/milestones/:id.json`.
- **API authentication** — the controller accepts Redmine API authentication as well as normal session authentication.

### Access control and localization

- Dedicated permissions: `manage_milestones` and `view_issue_estimated_hours`.
- Localized in English, German, Spanish, French, Korean, Dutch, Polish, Russian and Chinese.

## Compatibility

| Redmine | Ruby (CI-tested) | Status |
| --- | --- | --- |
| 7.0.x (7.0.4) | 3.3 | Supported — CI matrix |
| 6.1.x (6.1.7) | 3.3 | Supported — CI matrix |
| 5.1.x (5.1.13) | 3.2 | Supported — CI matrix |

The plugin declares `requires_redmine :version_or_higher => '5.0.0'`.

## Requirements

- Redmine 5.1.x, 6.1.x or 7.0.x.
- Ruby and database versions supported by your Redmine release.
- Bundler.
- If your platform builds the plugin's declared RMagick dependency, install ImageMagick development headers, for example `libmagickwand-dev` on Debian/Ubuntu.
- Database migration access for the plugin migrations (`milestones` and `milestone_versions` tables).

## Installation

1. Clone the plugin into your Redmine `plugins` directory:

   ```bash
   cd /path/to/redmine/plugins
   git clone https://github.com/Arean82/advanced_roadmap.git
   ```

2. From your Redmine root directory, install the gem dependencies:

   ```bash
   cd /path/to/redmine
   bundle config set --local without 'development test'
   bundle install
   ```

3. Run the plugin database migrations:

   ```bash
   bundle exec rake redmine:plugins:migrate RAILS_ENV=production
   ```

4. Restart your Redmine application server:

   ```bash
   sudo systemctl restart redmine
   ```

To upgrade, update the plugin directory and run the migration command again, then restart Redmine.

## Configuration

Open **Administration → Plugins → Advanced roadmap → Configure**.

| Setting | Default | Description |
| --- | --- | --- |
| Parallel effort custom field | *(none)* | Optional float `VersionCustomField` used to divide remaining hours by the number of parallel efforts. |
| Solved issues to estimate | `5` | Minimum number of closed issues required before the speed ratio is calculated. |
| Good speed ratio | `0.8` | Upper threshold for the good speed-ratio category. |
| Good speed ratio colour | `green` | CSS colour used for the good category. |
| Bad speed ratio | `1.2` | Lower threshold for the bad speed-ratio category. |
| Bad speed ratio colour | `orange` | CSS colour used for the bad category. |
| Very bad speed ratio | `1.5` | Lower threshold for the very bad speed-ratio category. |
| Very bad speed ratio colour | `red` | CSS colour used for the very bad category. |
| Milestone label | *(localized default)* | Override the singular milestone label. |
| Milestone plural label | *(localized default)* | Override the plural milestone label. |

## Permissions

| Permission | Scope | Purpose |
| --- | --- | --- |
| `view_issue_estimated_hours` | Project module `issue_tracking` | View estimated hours and derived effort metrics. |
| `manage_milestones` | Global permission | Create, edit and delete milestones from project settings and milestone pages. |

Time-tracking metrics on roadmap and version pages require both `view_time_entries` and `view_issue_estimated_hours`.

## Usage

### Roadmap and version pages

The roadmap page shows project totals, per-version progress bars, remaining hours, speed-adjusted remaining hours, parallel-effort projections and estimated due dates. When milestones exist, a filter bar lets you show only versions belonging to a selected milestone.

The normal Redmine version page is enhanced with the plugin's speed ratio, remaining hours, estimated delivery and parallel-effort rows.

### Milestones

Open **Project → Settings → Milestones** to create a milestone, set its due date and select the versions it contains. The milestone page displays grouped versions, totals, status and risk warnings, and links to CSV and JSON exports.

### Exports and JSON API

CSV export:

```text
GET /milestones/:id.csv
```

JSON endpoints:

```text
GET /projects/:project_id/milestones.json
GET /milestones.json
GET /milestones/:id.json
```

Example response shape for `GET /milestones/:id.json`:

```json
{
  "milestone": {
    "id": 1,
    "name": "Release 4.1",
    "description": "Next release",
    "milestone_effective_date": "2026-12-31",
    "completed": false,
    "overdue": false,
    "at_risk": false,
    "totals": {
      "estimated_hours": 40.0,
      "spent_hours": 12.0,
      "rest_hours": 28.0,
      "parallel_rest_hours": 28.0,
      "completed_pourcent": 30.0
    },
    "versions": [
      {
        "id": 10,
        "name": "v4.1",
        "status": "open",
        "effective_date": "2026-12-31",
        "completed_percent": 30,
        "closed_percent": 10,
        "estimated_hours": 40.0,
        "spent_hours": 12.0,
        "rest_hours": 28.0
      }
    ]
  }
}
```

Milestone creation and updates are performed through the Redmine HTML forms by users with `manage_milestones`.

## Development and testing

The plugin test suite follows Redmine's plugin test layout:

```text
test/
├── test_helper.rb
├── integration/advanced_roadmap_views_test.rb
└── unit/advanced_roadmap_models_test.rb
```

Run the tests from a Redmine checkout that contains this plugin in `plugins/advanced_roadmap`:

```bash
RAILS_ENV=test bundle exec rake db:create db:migrate
RAILS_ENV=test bundle exec rake redmine:plugins:migrate NAME=advanced_roadmap
RAILS_ENV=test bundle exec rake redmine:plugins:test NAME=advanced_roadmap
```

The GitHub Actions workflow [`.github/workflows/ci-cd.yml`](.github/workflows/ci-cd.yml) runs:

1. **Static validation** — Ruby syntax and locale YAML parsing.
2. **Plugin tests** — Redmine 5.1.13 / Ruby 3.2, Redmine 6.1.7 / Ruby 3.3 and Redmine 7.0.4 / Ruby 3.3 against SQLite.
3. **Release packaging** — on `v*` tags, after lint and tests pass, packages the plugin and publishes a GitHub release.

## Troubleshooting

### Version page returns 500: `undefined method 'estimated_speed' for an instance of Version`

Fixed in 4.0.1. Earlier versions registered their model patches inside a nested `to_prepare` callback that never ran when Redmine disabled code reloading (test and production). The plugin now applies its patches directly while Redmine's plugin initializer runs.

To verify the fix in a loaded Redmine environment:

```bash
bundle exec rails runner 'puts Version.included_modules.include?(AdvancedRoadmap::VersionPatch)'
```

It should print `true`.

### Bundler cannot build RMagick

Install ImageMagick development headers, for example on Debian/Ubuntu:

```bash
sudo apt-get install libmagickwand-dev
```

Then run `bundle install` again.

## Contributing

1. Fork the repository and create a topic branch.
2. Keep changes within the plugin and add or update tests for behaviour changes.
3. Run the plugin tests and the static validation commands listed above.
4. Open a pull request describing the change and the Redmine versions you tested.
