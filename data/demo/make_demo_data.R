# Generate the bundled TrialLens demo dataset from pharmaverseadam.
#
# pharmaverseadam ships ADSL/ADAE/ADLB/ADVS from the CDISC pilot, but its only
# ADTTE is oncology data with a DIFFERENT subject population. For a coherent
# demo (the patient-profile module cross-links subjects across datasets), we
# derive an ADTTE whose USUBJIDs match the pilot ADSL, and add an ITTFL the
# pilot ADSL lacks. Output is written as Parquet to data/demo/.
#
# Run via `make demo` or: Rscript data/demo/make_demo_data.R

suppressPackageStartupMessages({
  library(pharmaverseadam)
  library(dplyr)
  library(arrow)
})

out_dir <- "data/demo"
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)

utils::data("adsl", "adae", "adlb", "advs", package = "pharmaverseadam")

# --- ADSL: add ITTFL (all treated subjects are ITT in this demo) ----------
adsl <- adsl |>
  dplyr::mutate(ITTFL = dplyr::if_else(!is.na(.data$TRT01A), "Y", "N"))

# --- ADTTE: derive a coherent time-to-event dataset from pilot ADSL -------
# Endpoint: time to first adverse event (days) as the demo "event"; subjects
# with no AE are censored at their last known study day. This keeps a single
# USUBJID universe across all five datasets.
set.seed(42)
# Count only treatment-emergent AEs (start day >= 1); AEs recorded with a
# non-positive ASTDY pre-date treatment and must not yield a negative survival
# time. Subjects with no post-baseline AE are censored below.
first_ae <- adae |>
  dplyr::filter(!is.na(.data$ASTDY), .data$ASTDY >= 1) |>
  dplyr::group_by(.data$USUBJID) |>
  dplyr::summarise(
    aetime = min(.data$ASTDY),
    .groups = "drop"
  )

adtte <- adsl |>
  dplyr::select(
    dplyr::all_of(c("STUDYID", "USUBJID", "TRT01A", "TRT01P", "SAFFL",
                    "AGE", "SEX", "AGEGR1"))
  ) |>
  dplyr::left_join(first_ae, by = "USUBJID") |>
  dplyr::mutate(
    PARAMCD = "TTAE",
    PARAM = "Time to First Adverse Event (days)",
    maxday = round(stats::runif(dplyr::n(), 30, 200)),
    CNSR = dplyr::if_else(is.na(.data$aetime), 1L, 0L),
    AVAL = dplyr::if_else(is.na(.data$aetime), .data$maxday, .data$aetime),
    AVALU = "DAYS"
  ) |>
  dplyr::filter(.data$SAFFL == "Y") |>
  dplyr::select(-dplyr::all_of(c("aetime", "maxday")))

# --- write Parquet --------------------------------------------------------
arrow::write_parquet(adsl, file.path(out_dir, "adsl.parquet"))
arrow::write_parquet(adae, file.path(out_dir, "adae.parquet"))
arrow::write_parquet(adlb, file.path(out_dir, "adlb.parquet"))
arrow::write_parquet(advs, file.path(out_dir, "advs.parquet"))
arrow::write_parquet(adtte, file.path(out_dir, "adtte.parquet"))

message(sprintf(
  "Demo data written to %s: ADSL(%d) ADAE(%d) ADLB(%d) ADVS(%d) ADTTE(%d)",
  out_dir, nrow(adsl), nrow(adae), nrow(adlb), nrow(advs), nrow(adtte)
))
