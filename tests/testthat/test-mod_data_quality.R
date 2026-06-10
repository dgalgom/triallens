box::use(
  shiny[testServer],
  testthat[test_that, expect_true, expect_no_error],
)
box::use(app/view/mod_data_quality)

test_that("data quality module renders a report for a dataset", {
  cfg <- app_cfg()
  validation <- app_validation()
  audit <- make_test_audit()
  testServer(
    function(id) mod_data_quality$server(id, validation, cfg, audit$fn),
    {
      session$setInputs(dataset = "ADSL")
      session$flushReact()
      expect_no_error(output$report)
    }
  )
  expect_true(all(c("agents", "passed") %in% names(validation)))
})
