#' Append a meaningful action to the audit log
#'
#' Writes a single JSON object per line (JSONL) to an append-only log. Each
#' record captures who did what, when, in which module, and the relevant filter
#' or selection state. The log is never rewritten; rotation is an ops concern.
#'
#' @param event Short event identifier (e.g. "module_open", "filter_change",
#'   "export").
#' @param user Authenticated user id.
#' @param module Module name in which the action occurred.
#' @param state A list describing the current filter/selection state.
#' @param cfg A validated TrialLens configuration list. Audit is skipped when
#'   `cfg$audit$enabled` is not TRUE.
#' @param time Event time; defaults to the current time. Injectable for tests.
#'
#' @return TRUE if a record was written, FALSE if auditing is disabled,
#'   invisibly.
#' @importFrom jsonlite toJSON unbox
#' @export
tl_audit <- function(event, user, module, state = list(), cfg,
                     time = Sys.time()) {
  audit_cfg <- cfg[["audit"]] %||% list()
  if (!isTRUE(audit_cfg[["enabled"]])) {
    return(invisible(FALSE))
  }
  path <- audit_cfg[["path"]]
  if (is.null(path)) {
    stop("audit.path must be set when audit.enabled is TRUE", call. = FALSE)
  }
  dir <- dirname(path)
  if (!dir.exists(dir)) {
    dir.create(dir, recursive = TRUE, showWarnings = FALSE)
  }

  record <- list(
    ts = jsonlite::unbox(format(as.POSIXct(time, tz = "UTC"),
                                "%Y-%m-%dT%H:%M:%OS3Z", tz = "UTC")),
    user = jsonlite::unbox(user %||% NA_character_),
    module = jsonlite::unbox(module %||% NA_character_),
    event = jsonlite::unbox(event),
    state = state
  )
  line <- jsonlite::toJSON(record, auto_unbox = FALSE, null = "null",
                           na = "null")
  cat(line, "\n", file = path, sep = "", append = TRUE)
  invisible(TRUE)
}

#' Read an audit log back into a list of records
#'
#' Utility for tests and the data-quality / validation tooling.
#'
#' @param path Path to the JSONL audit log.
#'
#' @return A list of parsed records (one per line).
#' @importFrom jsonlite fromJSON
#' @export
tl_read_audit <- function(path) {
  if (!file.exists(path)) {
    return(list())
  }
  lines <- readLines(path, warn = FALSE)
  lines <- lines[nzchar(trimws(lines))]
  lapply(lines, jsonlite::fromJSON, simplifyVector = FALSE)
}
