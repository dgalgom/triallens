#' Apply study variable mappings to loaded data
#'
#' Standardizes per-study variable names onto canonical TrialLens columns so
#' that modules never need to know a study's specific variable names. Adds:
#'   - `TL_TRT`   treatment arm (from `mapping$treatment_var`)
#'   - `TL_VISIT` visit label (from `mapping$visit_var`)
#'   - `TL_VISITN` visit order (from `mapping$visit_order_var`)
#'   - `TL_SUBJID` subject id (from `mapping$subject_var`)
#' Canonical columns are added only where their source variable exists in a
#' given dataset.
#'
#' @param data A named list of ADaM data frames.
#' @param cfg A validated TrialLens configuration list.
#'
#' @return The list of data frames with canonical `TL_*` columns added.
#' @export
tl_apply_mapping <- function(data, cfg) {
  m <- cfg[["mapping"]]
  src <- c(
    TL_TRT = m[["treatment_var"]],
    TL_VISIT = m[["visit_var"]],
    TL_VISITN = m[["visit_order_var"]],
    TL_SUBJID = m[["subject_var"]]
  )
  lapply(data, function(df) .tl_add_canonical(df, src))
}

.tl_add_canonical <- function(df, src) {
  for (canon in names(src)) {
    from <- src[[canon]]
    if (!is.null(from) && from %in% names(df)) {
      df[[canon]] <- df[[from]]
    }
  }
  df
}

#' Treatment levels present in ADSL, reference arm first
#'
#' @param adsl The ADSL data frame.
#' @param cfg A validated TrialLens configuration list.
#'
#' @return A character vector of treatment arm levels, with the configured
#'   reference arm (`mapping$treatment_ref`) ordered first when present.
#' @importFrom stats na.omit
#' @export
tl_treatment_levels <- function(adsl, cfg) {
  var <- cfg[["mapping"]][["treatment_var"]]
  ref <- cfg[["mapping"]][["treatment_ref"]]
  if (!var %in% names(adsl)) {
    stop(sprintf("Treatment variable '%s' not found in ADSL", var),
         call. = FALSE)
  }
  levels_present <- sort(unique(stats::na.omit(as.character(adsl[[var]]))))
  if (!is.null(ref) && ref %in% levels_present) {
    levels_present <- c(ref, setdiff(levels_present, ref))
  }
  levels_present
}
