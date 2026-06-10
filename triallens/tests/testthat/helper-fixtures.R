# Shared fixtures for the triallens unit tests.

# A small, valid in-memory config (no file I/O).
tl_test_cfg <- function() {
  list(
    study = list(name = "T", protocol_id = "P", sponsor = "S",
                 triallens_version = "0.1.0"),
    branding = list(primary_color = "#000000", secondary_color = "#ffffff"),
    data = list(format = "parquet", path = "data/demo",
                datasets = list(ADSL = "adsl", ADAE = "adae", ADLB = "adlb",
                                ADVS = "advs", ADTTE = "adtte")),
    mapping = list(treatment_var = "TRT01A", treatment_ref = "Placebo",
                   visit_var = "AVISIT", visit_order_var = "AVISITN",
                   subject_var = "USUBJID"),
    modules = list(study_overview = list(enabled = TRUE),
                   adverse_events = list(enabled = FALSE)),
    flags = list(analysis_population = "SAFFL", itt_flag = "ITTFL"),
    auth = list(header = "X-SP-UserId", anonymous_fallback = "anon"),
    audit = list(path = tempfile(fileext = ".jsonl"), enabled = TRUE)
  )
}

# Minimal ADaM-like fixtures (no package data needed for unit tests).
tl_fake_adsl <- function() {
  data.frame(
    STUDYID = "S1",
    USUBJID = c("S1-001", "S1-002", "S1-003"),
    TRT01A = c("Placebo", "Drug", "Drug"),
    SAFFL = "Y", AGE = c(40, 55, 60), SEX = c("F", "M", "F"),
    stringsAsFactors = FALSE
  )
}

# Path to a bundled config fixture.
fixture <- function(name) testthat::test_path("fixtures", name)
