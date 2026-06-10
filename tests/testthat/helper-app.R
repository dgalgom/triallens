# Shared fixtures for the module test suite.
#
# Resolve box modules from the project root and bootstrap the bundled demo
# data once per test session. Modules are pure: they take a data reactive and
# never re-read files, so a single shared snapshot is sufficient.

.tl_root <- rprojroot::find_root(rprojroot::has_file("app.R"))
options(box.path = .tl_root)

box::use(
  triallens[tl_read_config, tl_load_study, tl_apply_mapping,
            tl_validate_study],
)

# Config and dataset paths in study.yml are project-relative; testthat may run
# files from tests/testthat. Evaluate the bootstrap with the working directory
# pinned to the project root so those relative paths resolve.
.tl_in_root <- function(expr) {
  old <- getwd()
  on.exit(setwd(old), add = TRUE)
  setwd(.tl_root)
  force(expr)
}

# Lazily-built, memoised bootstrap so each test file pays the cost at most once.
.tl_app_env <- new.env(parent = emptyenv())

app_cfg <- function() {
  if (is.null(.tl_app_env$cfg)) {
    .tl_app_env$cfg <- .tl_in_root(tl_read_config(
      "config/study.yml", "config/study.schema.yml"
    ))
  }
  .tl_app_env$cfg
}

app_data <- function() {
  if (is.null(.tl_app_env$data)) {
    .tl_app_env$data <- .tl_in_root(
      tl_apply_mapping(tl_load_study(app_cfg()), app_cfg())
    )
  }
  .tl_app_env$data
}

app_validation <- function() {
  if (is.null(.tl_app_env$validation)) {
    .tl_app_env$validation <- tl_validate_study(app_data(), app_cfg())
  }
  .tl_app_env$validation
}

# A no-op audit closure capturing events for assertions.
make_test_audit <- function() {
  events <- new.env(parent = emptyenv())
  events$log <- list()
  fn <- function(event, state = list()) {
    events$log[[length(events$log) + 1L]] <- list(event = event, state = state)
    invisible(TRUE)
  }
  list(fn = fn, events = function() events$log)
}
