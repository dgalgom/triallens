box::use(
  shiny[testServer, reactive],
  testthat[test_that, expect_s4_class, expect_gt],
)
box::use(app/view/mod_laboratory)

test_that("laboratory builds a shift table for the default analyte", {
  cfg <- app_cfg()
  data_r <- reactive(app_data())
  audit <- make_test_audit()
  testServer(
    function(id) mod_laboratory$server(id, data_r, cfg, audit$fn),
    {
      session$setInputs(param = "ALT")
      session$flushReact()
      expect_s4_class(shift_tbl(), "VTableTree")
      expect_gt(nrow(shift_tbl()), 0)
    }
  )
})

test_that("switching analyte rebuilds the filtered frame", {
  cfg <- app_cfg()
  data_r <- reactive(app_data())
  audit <- make_test_audit()
  testServer(
    function(id) mod_laboratory$server(id, data_r, cfg, audit$fn),
    {
      session$setInputs(param = "AST")
      session$flushReact()
      expect_gt(nrow(param_df()), 0)
    }
  )
})
