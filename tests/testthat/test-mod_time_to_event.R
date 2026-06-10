box::use(
  shiny[testServer, reactive],
  testthat[test_that, expect_s3_class, expect_true],
)
box::use(app/view/mod_time_to_event)

test_that("KM fit builds with no stratification", {
  cfg <- app_cfg()
  data_r <- reactive(app_data())
  audit <- make_test_audit()
  testServer(
    function(id) mod_time_to_event$server(id, data_r, cfg, audit$fn),
    {
      session$setInputs(strata = "(none)")
      session$flushReact()
      expect_s3_class(km_fit(), "survfit")
    }
  )
})

test_that("KM fit accepts a configured stratifier", {
  cfg <- app_cfg()
  strata <- cfg$modules$time_to_event$strata
  skip <- length(strata) == 0
  data_r <- reactive(app_data())
  audit <- make_test_audit()
  testServer(
    function(id) mod_time_to_event$server(id, data_r, cfg, audit$fn),
    {
      session$setInputs(strata = if (skip) "(none)" else strata[1])
      session$flushReact()
      expect_s3_class(km_fit(), "survfit")
    }
  )
})
