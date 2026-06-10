#' Required variables for an ADaM dataset class
#'
#' Returns the minimum set of variables TrialLens requires to be present for a
#' given ADaM dataset class. These drive the structural validation on load.
#'
#' @param class ADaM class: one of "ADSL", "ADAE", "ADLB", "ADVS", "ADTTE".
#'
#' @return A character vector of required variable names.
#' @export
tl_required_vars <- function(class) {
  reqs <- list(
    ADSL = c("STUDYID", "USUBJID", "TRT01A", "SAFFL", "AGE", "SEX"),
    ADAE = c("STUDYID", "USUBJID", "AEDECOD", "AEBODSYS", "AESEV", "TRTEMFL"),
    ADLB = c("STUDYID", "USUBJID", "PARAMCD", "PARAM", "AVAL", "AVISIT"),
    ADVS = c("STUDYID", "USUBJID", "PARAMCD", "PARAM", "AVAL", "AVISIT"),
    ADTTE = c("STUDYID", "USUBJID", "PARAMCD", "AVAL", "CNSR")
  )
  if (!class %in% names(reqs)) {
    stop(sprintf("Unknown ADaM class: '%s'", class), call. = FALSE)
  }
  reqs[[class]]
}

#' Validate a single ADaM dataset's structure
#'
#' Builds and interrogates a pointblank agent that checks for required
#' variables, non-null key fields, and (for ADSL) one row per subject.
#'
#' @param df A data frame to validate.
#' @param class ADaM class name (see [tl_required_vars()]).
#'
#' @return An interrogated pointblank agent.
#' @importFrom pointblank create_agent col_exists rows_distinct
#'   col_vals_not_null interrogate
#' @export
tl_validate_adam <- function(df, class) {
  required <- tl_required_vars(class)
  agent <- pointblank::create_agent(
    tbl = df,
    label = sprintf("TrialLens ADaM validation: %s", class)
  )
  for (v in required) {
    agent <- pointblank::col_exists(agent, columns = v)
  }
  if ("USUBJID" %in% names(df)) {
    agent <- pointblank::col_vals_not_null(agent, columns = "USUBJID")
  }
  if (class == "ADSL" && "USUBJID" %in% names(df)) {
    agent <- pointblank::rows_distinct(agent, columns = "USUBJID")
  }
  pointblank::interrogate(agent)
}

#' Validate every configured dataset in a study
#'
#' @param data A named list of ADaM data frames (as from `tl_load_study`).
#' @param cfg A validated TrialLens configuration list (reserved for
#'   config-driven custom rules).
#'
#' @return A list with `agents` (named list of interrogated agents) and
#'   `passed` (named logical vector; TRUE when all steps passed).
#' @importFrom stats setNames
#' @export
tl_validate_study <- function(data, cfg = NULL) {
  agents <- stats::setNames(
    lapply(names(data), function(class) tl_validate_adam(data[[class]], class)),
    names(data)
  )
  passed <- vapply(agents, tl_agent_passed, logical(1))
  list(agents = agents, passed = passed)
}

#' Whether all steps of an interrogated agent passed
#'
#' @param agent An interrogated pointblank agent.
#'
#' @return TRUE if every validation step passed completely.
#' @export
tl_agent_passed <- function(agent) {
  intel <- agent[["validation_set"]]
  if (is.null(intel) || nrow(intel) == 0L) {
    return(TRUE)
  }
  all(intel[["f_passed"]] >= 1, na.rm = TRUE)
}
