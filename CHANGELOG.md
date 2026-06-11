# Changelog

All notable changes to the TrialLens template are documented here.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## Versioning policy (per-client instances)

TrialLens is a **template configured per client**. Versioning rules:

- **MAJOR** — breaking change to the `config/study.yml` schema or a module
  interface (`mod_*_ui` / `mod_*_server`). Client configs require migration.
- **MINOR** — new module or feature; existing `study.yml` files keep working.
- **PATCH** — bug fix or validation fix; no config change.

Each client instance pins `study.triallens_version` in its `study.yml`. To
update a deployed client: bump the pin, apply any migration notes from the
relevant MAJOR/MINOR entry below, re-run the validation report, and re-deploy.

## [Unreleased]

### Added
- **Professional theme layer.** A custom Bootstrap 5 SCSS layer
  (`app/static/scss/triallens.scss`) adds a branded gradient navbar, elevated
  cards, refined value boxes and tables, status pills, and tabular numerals.
  Typography now uses configurable Google fonts (base/heading/code).
- **Light/dark mode toggle** in the navbar.
- **Branded navbar** with an optional logo (`branding.logo`, default
  `app/static/logo.svg`) and two new branding keys (`font_heading`,
  `font_code`); the whole UI re-skins from `primary_color` / `secondary_color`.
- **Value boxes** gained icons and accent themes; module card headers carry
  icons and inline export buttons; the Data Quality status list uses
  pass/fail pills.
- **User guide** documentation page with an annotated, screenshot-driven tour
  of every module, plus a **"TrialLens as a service"** page covering the value
  proposition, target buyers, packaging tiers, and delivery model.
- **GitHub Pages** publishing: the docs workflow now renders the Quarto site
  and deploys it to Pages; the executable validation summary render moved to
  the CI workflow.
- **Live demo** hosted on shinyapps.io, linked from the README and docs site.

### Fixed
- **CI** dependency resolution: the repo root has no `DESCRIPTION` (it is a
  rhino app, not a package), so `setup-r-dependencies` now resolves
  `deps::triallens` from the package subdirectory instead of defaulting to a
  non-existent root project.
- **Docker** build on the Ubuntu 24.04 "noble" base (`rocker/r-ver:4.4.2`):
  switched the Posit binary mirror from `jammy` to `noble` and updated the
  runtime apt packages to their noble names, including the `time_t64`
  transition (`libcurl4t64`, `libssl3t64`, `libpng16-16t64`, `libtiff6`).
- **shinyapps.io deploy** bundle now includes `rhino.yml` (required by
  `rhino::app()` at boot) and installs the internal package with
  `subdir = "triallens"`.

[Unreleased]: https://github.com/dgalgom/triallens/compare/v0.1.0...HEAD

## [0.1.0] - 2026-06-10

Initial release of the TrialLens template.

### Added
- Template scaffolding: rhino project structure, renv lockfile, Makefile,
  Apache-2.0 license, NOTICE with third-party attributions.
- `config/study.yml` contract with schema validation and per-key documentation
  (`config/README.md`).
- Internal R package **{triallens}** holding the logic core: config validation,
  ingest (xpt/parquet/rds), ADaM validation (pointblank), variable mapping,
  header-based auth, JSONL audit log, and table/plot exporters. Passes
  `R CMD check` (status OK) with 98.6% test coverage (56 tests).
- Demo data generator deriving a coherent five-dataset (ADSL/ADAE/ADLB/ADVS/
  ADTTE) study from pharmaverseadam.
- Six clinical Shiny modules in `app/view`: study overview, adverse events
  (with severity/relatedness filters, AE risk plot, and a drill-down that
  cross-links to the patient profile), laboratory (shift table, longitudinal,
  optional eDISH), time-to-event (KM with risk table + stratification),
  patient profile, and data quality. 17 module tests.
- shinytest2 end-to-end test (browser-driven; runs in CI).
- Multi-stage Dockerfile (< 2.5 GB target), ShinyProxy deployment example, and
  GitHub Actions workflows for CI, Docker build/size, and docs.
- Quarto docs site (architecture, modules, deployment, sponsor one-pager) and a
  validation pack: requirements traceability matrix and an executable
  validation summary with a sign-off process.

### Architecture decisions
- **Pure custom Shiny modules** instead of the `teal` framework (per project
  owner). `teal`/`teal.modules.*` are not dependencies; `tern`/`rtables`/
  `ggsurvfit` provide the clinical content.
- **Logic in an internal R package** rather than box modules alone, so the
  analytic core is unit-testable and `R CMD check`-able and the coverage gate
  is enforceable.
- **rhino kept, shipped as source** to honour its LGPL-3 license.

[0.1.0]: https://github.com/dgalgom/triallens/releases/tag/v0.1.0
