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
- Initial template scaffolding: rhino project structure, renv lockfile,
  Makefile, Apache-2.0 license, NOTICE with third-party attributions.
- `config/study.yml` contract with schema validation and per-key documentation.
- Logic core (`app/logic/`): config, ingest (xpt/parquet/rds), ADaM validation
  (pointblank), variable mapping, header-based auth, JSONL audit log, exporters.
- Six clinical Shiny modules: study overview, adverse events, laboratory,
  time-to-event, patient profile, data quality.
- testthat unit suite, shinytest2 end-to-end suite.
- Multi-stage Dockerfile, ShinyProxy example, GitHub Actions CI.
- Quarto docs site and validation pack (RTM + signed-report template).

### Changed
- Architecture decision: **pure custom Shiny modules** instead of the `teal`
  framework (per project owner). `teal`/`teal.modules.*` removed from
  dependencies; `tern`/`rtables`/`ggsurvfit` retained for clinical content.

[Unreleased]: https://example.com/triallens/compare/v0.1.0...HEAD
