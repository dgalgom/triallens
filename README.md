<div align="center">
  <img src="app/static/logo.svg" alt="TrialLens" width="72" height="72" />
  <h1>TrialLens</h1>
  <p><strong>A configurable CDISC ADaM clinical data review dashboard.</strong><br/>
  Point it at a study's ADaM datasets, edit one config file, and review
  enrollment, adverse events, labs, time-to-event, patient profiles, and data
  quality in the browser — no per-study development.</p>

  <p>
    <a href="https://github.com/dgalgom/triallens/actions/workflows/ci.yml"><img src="https://github.com/dgalgom/triallens/actions/workflows/ci.yml/badge.svg" alt="CI"></a>
    <a href="https://github.com/dgalgom/triallens/actions/workflows/docs.yml"><img src="https://github.com/dgalgom/triallens/actions/workflows/docs.yml/badge.svg" alt="Docs"></a>
    <img src="https://img.shields.io/badge/coverage-98.6%25-brightgreen" alt="Coverage">
    <img src="https://img.shields.io/badge/license-Apache--2.0-blue" alt="License">
    <img src="https://img.shields.io/badge/R-%E2%89%A5%204.4-276DC3" alt="R >= 4.4">
  </p>

  <p>
    <a href="https://dgalgom.github.io/triallens/"><strong>Documentation &amp; user guide</strong></a> ·
    <a href="https://dgalgom.github.io/triallens/business.html">For buyers</a> ·
    <a href="https://dgalgom.github.io/triallens/user-guide.html">Interface tour</a>
  </p>
</div>

<p align="center">
  <img src="docs/images/overview.png" alt="TrialLens dashboard" width="900" />
</p>

> **Live demo:** **<https://dgalgom.shinyapps.io/triallens-demo/>** — a hosted
> instance of the bundled demo study for hands-on inspection. (See
> [Deploy a live demo](#deploy-a-live-demo) to publish your own.)

## Why TrialLens

Every trial re-builds the same review plumbing — bespoke dashboards over ADaM
data, hand-built demographic/AE tables, re-derived KM curves, ad-hoc data
checks — and each bespoke build has to be re-validated. TrialLens is a
**pre-built, pre-validated** review layer over standard CDISC ADaM data, so the
engineering and validation cost is paid once and reused across a portfolio.

Read the full case in [**TrialLens as a service**](https://dgalgom.github.io/triallens/business.html).

## What's inside

- **Six review modules** — study overview, adverse events (with an AE risk
  plot and patient drill-down), laboratory (shift table, longitudinal, eDISH),
  time-to-event (KM + risk table), patient profile, and data quality.
- **Three ingestion formats** — SAS transport (`.xpt`), Parquet, and RDS.
- **Validation on load** — every dataset is structurally checked with
  {pointblank}; results surface in the Data Quality module.
- **Regulatory-friendly outputs** — tables to Word/PDF via {rtables}, plots to
  PNG/SVG.
- **Security scaffolding** — header-based auth (ShinyProxy / Posit Connect) and
  an append-only JSONL audit trail.
- **Validation pack** — a requirements traceability matrix and an executable
  validation summary your QA can sign.

## Quick start (local)

Requires R ≥ 4.4 and the system libraries for `arrow`, `V8`, and `pointblank`.

```bash
# restore the locked dependency library
R -e 'renv::restore()'

# generate the bundled demo data, then launch the app
make demo
# → opens http://127.0.0.1:3838
```

Or run it directly:

```r
options(box.path = getwd())
source("data/demo/make_demo_data.R")   # one-off: build demo Parquet
shiny::runApp("app.R")
```

## Configure for your study

A new study is a **single config change** — no code edits. Edit
`config/study.yml`: dataset paths/format, variable `mapping`, enabled
`modules`, and `branding`. Every key is documented in
[`config/README.md`](config/README.md), and the schema is enforced on boot.

```yaml
study:    { name: "ACME-204", protocol_id: "ACME-204", sponsor: "ACME Bio", ... }
data:     { format: parquet, path: "data/acme204", datasets: { ADSL: adsl, ... } }
mapping:  { treatment_var: TRT01A, treatment_ref: Placebo, ... }
modules:  { adverse_events: { enabled: true, risk_ref: Placebo }, ... }
branding: { primary_color: "#1B5E61", secondary_color: "#C8A84B", logo: "..." }
```

## Project layout

```
app/                 rhino Shiny app (thin UI modules + theme)
  view/              one self-contained module per review area
  logic/             app bootstrap + theme
  static/            branding assets + custom SCSS theme layer
triallens/           internal R package: the tested analytic logic core
config/              study.yml contract + schema + docs
data/demo/           demo data generator (pharmaverseadam)
deploy/              multi-stage Dockerfile, ShinyProxy + shinyapps examples
docs/                Quarto documentation site (published to GitHub Pages)
validation/          requirements traceability matrix + validation summary
tests/               module + e2e (shinytest2) tests
```

The analytic logic lives in the internal **{triallens}** package so it is
unit-tested and `R CMD check`-clean (98.6% coverage) independently of the UI.

## Deployment

A self-contained Docker image fronted by ShinyProxy (or Posit Connect) handles
auth and forwards the user identity to the container.

```bash
make docker        # build the multi-stage image
make docker-size   # build, then assert the image is < 2.5 GB
docker run --rm -p 3838:3838 triallens:latest
```

See the [deployment guide](https://dgalgom.github.io/triallens/deployment.html)
for auth, the audit trail, and pointing the image at a real study.

### Deploy a live demo

A public demo (the bundled study) can be hosted on shinyapps.io:

```r
source("deploy/shinyapps/deploy.R")   # see that script for prerequisites
```

## Documentation

The full site is published to **GitHub Pages**:
<https://dgalgom.github.io/triallens/>

- [User guide](https://dgalgom.github.io/triallens/user-guide.html) — interface tour
- [Architecture](https://dgalgom.github.io/triallens/architecture.html)
- [Modules](https://dgalgom.github.io/triallens/modules.html)
- [Deployment](https://dgalgom.github.io/triallens/deployment.html)
- [For buyers](https://dgalgom.github.io/triallens/business.html)

## License

Apache-2.0 — see [`LICENSE`](LICENSE) and [`NOTICE`](NOTICE) for third-party
attributions. TrialLens builds on the pharmaverse ({tern}, {rtables},
{pointblank}, {ggsurvfit}) and {rhino}.
