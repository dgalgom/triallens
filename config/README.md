# TrialLens configuration (`study.yml`)

`config/study.yml` is the **single file you change to deploy TrialLens against
a new study**. It is validated on boot against `config/study.schema.yml`; an
invalid file fails fast with a list of every problem found.

Edit `study.yml`, drop the study's ADaM files where `data.path` points, supply
a logo, and launch. No code changes are required for a standard configuration.

---

## Top-level keys

### `study`
Identifying metadata, shown in the header and exports.

| Key | Type | Required | Description |
|---|---|---|---|
| `name` | string | yes | Human-readable study name (app title bar). |
| `protocol_id` | string | yes | Protocol identifier (e.g. `TL-001`). |
| `sponsor` | string | yes | Sponsor organisation name. |
| `triallens_version` | string | yes | Template version this config targets (semver, e.g. `0.1.0`). Drives the per-client update workflow — see the root `CHANGELOG.md`. |

### `branding`
Visual identity. Colours are applied through the bslib theme.

| Key | Type | Required | Description |
|---|---|---|---|
| `logo` | string | no | Path (relative to project root) to a PNG/SVG logo, e.g. `app/static/logo.png`. Omit for no logo. |
| `primary_color` | string | yes | Hex colour for primary UI accents (e.g. `#1B5E61`). |
| `secondary_color` | string | yes | Hex colour for secondary accents (e.g. `#C8A84B`). |
| `font_base` | string | no | Base font family name (e.g. `Inter`). Falls back to the bslib default if absent. |

### `data`
Where the ADaM datasets live and how to read them.

| Key | Type | Required | Description |
|---|---|---|---|
| `format` | enum | yes | One of `xpt`, `parquet`, `rds`. Determines the reader and the file extension. |
| `path` | string | yes | Directory containing the dataset files. |
| `datasets` | map | yes | Maps each ADaM class to its filename **without extension**. Keys: `ADSL`, `ADAE`, `ADLB`, `ADVS`, `ADTTE` (all required). |

Example: with `format: parquet`, `path: data/demo`, and `datasets.ADSL: adsl`,
the app reads `data/demo/adsl.parquet`.

### `mapping`
Maps the study's variable names onto TrialLens' canonical columns so modules
are study-agnostic.

| Key | Type | Required | Description |
|---|---|---|---|
| `treatment_var` | string | yes | Actual-treatment arm variable (e.g. `TRT01A`). |
| `treatment_ref` | string | yes | Reference arm level for risk/KM comparisons (e.g. `Placebo`). Must be a value present in `treatment_var`. |
| `visit_var` | string | yes | Visit label variable (e.g. `AVISIT`). |
| `visit_order_var` | string | yes | Numeric visit-ordering variable (e.g. `AVISITN`). |
| `subject_var` | string | yes | Unique subject identifier (e.g. `USUBJID`). |

### `modules`
Enables/disables modules and supplies per-module options. Each key is a module;
set `enabled: true|false`. Unknown module keys are rejected on boot.

| Module | Options | Description |
|---|---|---|
| `study_overview` | `enabled` | Enrollment/disposition + demographics. |
| `adverse_events` | `enabled`, `risk_ref` | AE summary/explorer. `risk_ref` is the comparison arm for the AE risk plot. |
| `laboratory` | `enabled`, `edish` | Lab shift/longitudinal views. `edish: true` enables the Hy's Law eDISH plot. |
| `time_to_event` | `enabled`, `strata` | Kaplan–Meier. `strata` is a list of ADSL variables offered as stratifiers (e.g. `["SEX","AGEGR1"]`). |
| `patient_profile` | `enabled` | Single-subject timeline. |
| `data_quality` | `enabled` | In-app pointblank validation report. |

### `flags`
Analysis-population flags used to subset data.

| Key | Type | Required | Description |
|---|---|---|---|
| `analysis_population` | string | yes | Population flag for AE/lab analyses (e.g. `SAFFL`). |
| `itt_flag` | string | no | ITT population flag (e.g. `ITTFL`). |

### `auth`
External authentication (ShinyProxy / Posit Connect inject the user via header).

| Key | Type | Required | Description |
|---|---|---|---|
| `header` | string | yes | HTTP header carrying the authenticated user id (e.g. `X-SP-UserId` for ShinyProxy). |
| `anonymous_fallback` | string | no | Identity used when no header is present (local dev). Defaults to `anonymous`. |

### `audit`
Append-only audit trail of meaningful actions.

| Key | Type | Required | Description |
|---|---|---|---|
| `path` | string | yes | Path to the JSONL audit log (e.g. `logs/audit.jsonl`). Created if absent. |
| `enabled` | logical | yes | `true` to record actions; `false` disables auditing entirely. |

---

## Validation

On boot, `triallens::tl_read_config()` validates the file against the schema.
Errors are reported together, for example:

```
Invalid study configuration:
  - study.sponsor: required key missing
  - data.format: must be one of {xpt, parquet, rds}, got 'csv'
```

To validate without launching the app:

```r
triallens::tl_read_config("config/study.yml", "config/study.schema.yml")
```

## Required ADaM variables

Each dataset is structurally checked on load. Minimum required variables:

| Class | Required variables |
|---|---|
| ADSL | `STUDYID`, `USUBJID`, `TRT01A`, `SAFFL`, `AGE`, `SEX` |
| ADAE | `STUDYID`, `USUBJID`, `AEDECOD`, `AEBODSYS`, `AESEV`, `TRTEMFL` |
| ADLB | `STUDYID`, `USUBJID`, `PARAMCD`, `PARAM`, `AVAL`, `AVISIT` |
| ADVS | `STUDYID`, `USUBJID`, `PARAMCD`, `PARAM`, `AVAL`, `AVISIT` |
| ADTTE | `STUDYID`, `USUBJID`, `PARAMCD`, `AVAL`, `CNSR` |

The Data Quality module surfaces any failures in-app.
