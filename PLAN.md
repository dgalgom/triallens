# TrialLens — Implementation Plan

> A commercial, reusable clinical data review dashboard **template** in R/Shiny.
> Built on the pharmaverse (`teal`/`tern`/`rtables`) with a `rhino` project
> structure. Configurable per client via a single `config/study.yml`.

**Status of this document:** living plan. Skim it before letting implementation
run — the *module interface* decisions (Section 4) are the long-lived API you
configure clients against for years.

---

## 0. Decisions already locked

| Topic | Decision | Rationale |
|---|---|---|
| Project framework | **`rhino`** (LGPL-3), "ship source" delivery model | User decision. LGPL-compliant because clients receive source and can replace the rhino component. |
| Module architecture | **Pure custom Shiny modules** (no `teal`) | User decision. Exact `mod_*` signature for max interface control + clean tests. `teal`/`teal.modules.*` dropped from deps; `tern`/`rtables`/`ggsurvfit` retained for clinical content. Deviation from stated stack, accepted. |
| Logic packaging | **Internal R package `triallens/`** consumed by the rhino app | User decision. covr cannot trace coverage through rhino `box` modules; an internal package gives native `covr` coverage, real `R CMD check`, and roxygen docs — satisfying three quality gates cleanly. App modules call `triallens::tl_*`. **Verified: 56 tests pass, 98.6% coverage, R CMD check Status OK.** |
| License of *our* code | **Apache-2.0** (matches teal stack; patent grant) | Permissive, lets clients/sub-CROs use it; consistent with bundled deps. |
| R version | Pin **4.4.x** via renv (env has 4.4.2) | Matches `>= 4.4` requirement; 4.4.2 is the floor we lock. |
| Demo data | `pharmaverseadam` (Apache-2.0+) | Bundled, no PHI, redistributable. |
| Quarto | Sources committed; rendered in Docker / CI (quarto absent locally) | Deliverable independent of local install. |

### License audit (all clear for commercial use)
- Apache-2.0: `teal`, `teal.modules.clinical`, `teal.modules.general`, `tern`,
  `rtables`, `pharmaverseadam`.
- MIT: `haven`, `bslib`, `shinytest2`, `ggsurvfit`, `pointblank`, plus tidyverse.
- LGPL-3: `rhino` only — handled via ship-source model above.

---

## 1. Top-level file structure

```
TrialLens/
├── PLAN.md                      # this file
├── CHANGELOG.md                 # Keep-a-Changelog format, semver
├── LICENSE                      # Apache-2.0 (our code)
├── NOTICE                       # third-party attributions (rhino LGPL notice etc.)
├── README.md
├── Makefile                     # demo / test / lint / docs / docker targets
├── renv.lock                    # full dependency lock
├── .Rprofile                    # renv bootstrap
├── rhino.yml                    # rhino config
├── app.R                        # rhino entrypoint -> app/main.R
├── config/
│   ├── study.yml                # THE per-client config (only file that changes)
│   ├── study.schema.yml         # schema used to validate study.yml on boot
│   └── README.md                # documents every config key
├── app/
│   ├── main.R                   # boot: load config, auth, audit, assemble teal app
│   ├── logic/                   # pure, testable, non-Shiny ("box" modules)
│   │   ├── config.R             # read + validate study.yml against schema
│   │   ├── ingest.R             # read .xpt/.parquet/.rds  -> data.frame
│   │   ├── validate_adam.R      # pointblank rules per dataset class
│   │   ├── mapping.R            # apply treatment/visit var mappings from config
│   │   ├── auth.R               # read user from HTTP header (ShinyProxy/Connect)
│   │   ├── audit.R              # append-only JSONL audit logger
│   │   └── exporters.R          # rtables -> docx/pdf, plot -> png/svg helpers
│   ├── view/                    # Shiny modules (one dir per clinical module)
│   │   ├── mod_study_overview.R
│   │   ├── mod_adverse_events.R
│   │   ├── mod_laboratory.R
│   │   ├── mod_time_to_event.R
│   │   ├── mod_patient_profile.R
│   │   └── mod_data_quality.R
│   ├── static/                  # css, client logo(s), favicon
│   └── styles/                  # bslib theme assembled from config branding
├── data/
│   └── demo/                    # cached pharmaverseadam exports (.parquet) for `make demo`
├── tests/
│   ├── testthat/                # unit tests for app/logic/* (>=85% coverage)
│   │   ├── test-config.R
│   │   ├── test-ingest.R
│   │   ├── test-validate_adam.R
│   │   ├── test-mapping.R
│   │   ├── test-auth.R
│   │   ├── test-audit.R
│   │   └── test-exporters.R
│   └── shinytest2/              # e2e: boot, render each module, AE filter updates table
│       └── test-app.R
├── validation/
│   ├── requirements.csv         # RTM: requirement_id -> description -> test_file -> module
│   ├── validation_summary.qmd   # signed test-run report template
│   └── README.md                # how to generate a signed validation report
├── docs/                        # Quarto site
│   ├── _quarto.yml
│   ├── index.qmd                # architecture overview
│   ├── modules.qmd              # module guide (interfaces, config keys)
│   ├── deployment.qmd           # Docker + ShinyProxy + Connect
│   └── one-pager.qmd            # non-technical prospect one-pager
├── deploy/
│   ├── Dockerfile               # multi-stage, target < 2.5 GB
│   ├── .dockerignore
│   ├── shinyproxy/              # example application.yml
│   └── entrypoint.sh
└── .github/workflows/
    ├── ci.yml                   # lint, test, coverage, R CMD check (logic pkg), quarto
    └── docker.yml               # docker build + size assertion
```

---

## 2. Configuration contract (`config/study.yml`)

The app boots against a new study with ONLY this file changing. Keys:

```yaml
study:
  name: "Demo Study TL-001"
  protocol_id: "TL-001"
  sponsor: "Acme Bio"
branding:
  logo: "app/static/acme-logo.png"   # path relative to project root
  primary_color: "#1B5E61"
  secondary_color: "#C8A84B"
  font_base: "Inter"
data:
  format: "parquet"                  # one of: xpt | parquet | rds
  path: "data/demo"                  # dir containing ADSL/ADAE/ADLB/ADVS/ADTTE.*
  datasets:                          # logical name -> filename (sans ext)
    ADSL: "adsl"
    ADAE: "adae"
    ADLB: "adlb"
    ADVS: "advs"
    ADTTE: "adtte"
mapping:
  treatment_var: "TRT01A"            # arm variable
  treatment_ref: "Placebo"          # reference level for risk/KM
  visit_var: "AVISIT"
  visit_order_var: "AVISITN"
  subject_var: "USUBJID"
modules:                             # enable/disable + per-module options
  study_overview: { enabled: true }
  adverse_events: { enabled: true, risk_ref: "Placebo" }
  laboratory:     { enabled: true, edish: true }
  time_to_event:  { enabled: true, strata: ["SEX","AGEGR1"] }
  patient_profile:{ enabled: true }
  data_quality:   { enabled: true }
flags:
  analysis_population: "SAFFL"       # safety pop flag for AE/lab
  itt_flag: "ITTFL"
auth:
  header: "X-SP-UserId"              # HTTP header carrying authenticated user
  anonymous_fallback: "anonymous"    # dev-only
audit:
  path: "logs/audit.jsonl"
  enabled: true
```

`config/study.schema.yml` enforces types/enums/required keys; `app/logic/config.R`
validates on boot and fails fast with an actionable message.

---

## 3. Cross-cutting logic interfaces (`app/logic/`)

Pure functions, fully namespaced, roxygen-documented, no Shiny. These are the
unit-tested core that drives the >=85% coverage gate.

```r
# config.R
tl_read_config(path = "config/study.yml") -> list           # validated config
tl_validate_config(cfg, schema) -> cfg | stop()

# ingest.R
tl_read_dataset(path, format) -> data.frame                  # xpt|parquet|rds
tl_load_study(cfg) -> named list of ADaM data.frames

# validate_adam.R
tl_required_vars(class) -> character                         # per ADSL/ADAE/...
tl_validate_adam(df, class) -> pointblank agent (interrogated)
tl_validate_study(data, cfg) -> list(agents=..., passed=logical)

# mapping.R
tl_apply_mapping(data, cfg) -> data                          # standardize trt/visit
tl_treatment_levels(adsl, cfg) -> character

# auth.R
tl_user_from_request(req, cfg) -> character                  # header read, fallback

# audit.R
tl_audit(event, user, module, state, cfg) -> invisible(TRUE) # append JSONL line

# exporters.R
tl_export_table(tbl, file, format = c("docx","pdf")) -> path # rtables exporters
tl_export_plot(plot, file, format = c("png","svg")) -> path
```

---

## 4. Module interfaces (THE long-lived API — review carefully)

All six are standard Shiny modules with a consistent signature so the config
layer can enable/assemble them uniformly. Each lives in `app/view/` with a
matching test. Clinical modules wrap `teal`/`tern` where possible; bespoke plots
(eDISH, AE volcano, patient timeline) are custom `tern`/`ggplot2`.

Common contract:

```r
# UI
mod_<name>_ui(id, cfg)            # id namespaced; cfg supplies labels/branding

# Server
mod_<name>_server(id, data, cfg, audit)   # data = reactive(list of ADaM dfs)
                                          # audit = function(event, state)
# returns: reactive of the module's current filter/selection state (for audit
#          + patient-profile cross-linking)
```

Per-module specifics:

1. **study_overview** — `tern` demographics table (`s_summary`/`build_table`),
   disposition/enrollment flow. Inputs: ADSL. Exports: demographics table docx/pdf.
2. **adverse_events** — AE summary by SOC/PT (`tern` AE tables), severity &
   relatedness filters, interactive volcano-style AE risk plot (rate diff vs
   -log10 p by PT, treatment vs ref), patient-level drill-down table. Inputs:
   ADAE+ADSL. Emits selected USUBJID to patient_profile.
3. **laboratory** — shift tables (baseline->post by grade), Hy's Law eDISH
   scatter (peak ALT vs peak TBILI in xULN, quadrant lines), longitudinal
   spaghetti with reference ranges. Inputs: ADLB(+ADSL).
4. **time_to_event** — `ggsurvfit` KM curves + risk table, stratification controls
   from `modules.time_to_event.strata`. Inputs: ADTTE(+ADSL).
5. **patient_profile** — single-subject timeline merging AE intervals, lab points,
   exposure. Subject selector synced from AE drill-down. Inputs: all.
6. **data_quality** — renders `pointblank` agent reports from `tl_validate_study`
   in-app (pass/fail per dataset, failing rows). Inputs: validation result.

### Why this signature
- `data` as a reactive list means the global teal/`filter_panel` selection flows
  into every module identically; modules never re-read files.
- Returning a reactive state object gives us (a) the audit trail payload and
  (b) cross-module linking (AE -> patient profile) without globals.
- `cfg` passed everywhere keeps branding/labels/flags out of module internals.

---

## 5. Security & compliance scaffolding

- **Auth**: `tl_user_from_request()` reads `cfg$auth$header` (ShinyProxy sets
  `X-SP-UserId`; Connect via `session$user`). Dev fallback configurable.
- **Audit**: every meaningful action (module open, filter change, export) calls
  `audit()` -> `tl_audit()` -> append one JSON object per line to
  `cfg$audit$path` (user, ts ISO-8601 UTC, module, event, state). Append-only;
  never rewrites. Rotated by ops, not the app.
- **Validation/**: RTM CSV maps each requirement to its test file(s); the Quarto
  summary renders test + coverage results into a signable report.

---

## 6. Quality gates -> how each is met

| Gate | Mechanism |
|---|---|
| testthat >=85% coverage | unit tests on all `app/logic/*`; `covr` report in CI artifact + `make coverage` |
| shinytest2 e2e | `tests/shinytest2/test-app.R`: boot demo, assert each module renders, drive AE filter -> assert table changes |
| CI: lint/test/cov/RCMDcheck/docker | `.github/workflows/ci.yml` + `docker.yml`; logic packaged as internal pkg for `R CMD check` |
| Docker < 2.5 GB | multi-stage: builder installs renv+compiles; runtime = rocker/r-ver slim + only runtime libs; size assertion in CI |
| `make demo` | caches pharmaverseadam to `data/demo/*.parquet`, launches app with demo `study.yml` |

---

## 7. Versioning & per-client update strategy (semver)

- **Template** versioned `MAJOR.MINOR.PATCH` in `DESCRIPTION`/`CHANGELOG.md`.
  - MAJOR: breaking change to `study.yml` schema or module interface.
  - MINOR: new module/feature, backward-compatible config.
  - PATCH: bug/validation fix, no config change.
- **Client instances** pin a template version in their `study.yml`
  (`triallens_version:`). Update = bump pin, run schema migration notes from
  CHANGELOG, re-run validation report. Documented in `docs/deployment.qmd`.

---

## 8. Build order (execution sequence)

1. Scaffolding: renv, rhino skeleton, LICENSE/NOTICE/CHANGELOG, Makefile.
2. `app/logic/*` + unit tests (config, ingest, validate, mapping, auth, audit, exporters).
3. Demo data cache + `config/study.yml` + schema.
4. Modules (1->6), each with its test, wired into `app/main.R` via teal.
5. shinytest2 e2e.
6. Dockerfile + ShinyProxy example + entrypoint.
7. Quarto docs (4 pages) + validation RTM/summary.
8. CI workflows.
9. Final pass: lint/style, coverage check, CHANGELOG, tag v0.1.0.
```
