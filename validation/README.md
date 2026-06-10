# TrialLens validation pack

This directory holds the computerised-system-validation (CSV) evidence for
TrialLens. It is designed so a sponsor's quality function can review and sign a
release.

## Contents

| File | Purpose |
|---|---|
| `requirements_traceability_matrix.csv` | Each requirement traced to its implementation and the automated test that verifies it. |
| `validation_summary.qmd` | Executable report: renders the RTM, runs the package and module test suites, asserts the coverage gate, captures the environment, and provides the sign-off block. |

## Producing a signed validation record

1. In the validated environment (or via the CI *Docs* workflow), render the
   summary:

   ```bash
   make validate          # quarto render validation/validation_summary.qmd
   ```

   The report fails to render if any suite has a failure or coverage falls
   below 85%, so a successfully rendered report is itself evidence the gates
   passed.

2. Record the release reference at the foot of the report: the commit SHA, the
   released Docker image digest, and the CI run URL.

3. Have the Author/System Owner, an Independent Reviewer, and Quality Assurance
   complete and sign the approval table. Retain the signed PDF in the
   validation file alongside the image digest.

## Notes

- The end-to-end (`tests/testthat/test-e2e-app.R`) test is browser-driven and
  runs in CI where headless Chrome is available; cite the CI run for its result.
- The RTM references test files in both `triallens/tests/testthat/` (logic
  package) and `tests/testthat/` (Shiny modules + e2e).
