# End-to-end smoke test driven by a real (headless Chrome) browser via
# shinytest2. Confirms the app boots, the navbar exposes the enabled modules,
# the Study Overview demographics table renders, and changing the Adverse
# Events severity filter updates the on-screen AE table.
#
# Requires Chrome/Chromium. Skipped automatically when unavailable (e.g. a CI
# job without a browser) so the unit suite still runs everywhere.

box::use(
  shinytest2[AppDriver],
  testthat[test_that, expect_true, skip, skip_on_cran, expect_no_error],
)

has_chrome <- function() {
  !inherits(try(chromote::find_chrome(), silent = TRUE), "try-error") &&
    nzchar(chromote::find_chrome() %||% "")
}

`%||%` <- function(x, y) if (is.null(x)) y else x

test_that("app boots, renders modules, and AE filter updates the table", {
  skip_on_cran()
  if (!has_chrome()) skip("Chrome/Chromium not available for shinytest2.")

  root <- rprojroot::find_root(rprojroot::has_file("app.R"))
  app <- AppDriver$new(
    app_dir = root, name = "triallens-e2e",
    load_timeout = 60 * 1000, timeout = 30 * 1000,
    seed = 42
  )
  on.exit(app$stop(), add = TRUE)

  # The navbar title and module tabs are present.
  html <- app$get_html("body")
  expect_true(grepl("Study Overview", html, fixed = TRUE))
  expect_true(grepl("Adverse Events", html, fixed = TRUE))

  # Study Overview demographics table rendered (rtables emits an <table>).
  expect_true(grepl("<table", app$get_html("body"), fixed = TRUE))

  # Navigate to Adverse Events and capture the AE table, then narrow the
  # severity filter and confirm the rendered HTML changes.
  app$set_inputs(`app-nav` = "Adverse Events", wait_ = TRUE)
  app$wait_for_idle(timeout = 20 * 1000)
  before <- app$get_html("#app-adverse_events-ae_table")

  app$set_inputs(`app-adverse_events-severity` = "SEVERE", wait_ = TRUE)
  app$wait_for_idle(timeout = 20 * 1000)
  after <- app$get_html("#app-adverse_events-ae_table")

  expect_true(!identical(before, after))
})
