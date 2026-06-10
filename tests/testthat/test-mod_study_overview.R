box::use(
  shiny[testServer, reactive],
  testthat[test_that, expect_true, expect_s4_class, expect_gt],
)
box::use(app/view/mod_study_overview)

test_that("study overview builds a demographics rtable", {
  cfg <- app_cfg()
  data_r <- reactive(app_data())
  audit <- make_test_audit()
  testServer(
    function(id) mod_study_overview$server(id, data_r, cfg, audit$fn),
    {
      session$flushReact()
      expect_s4_class(demo_tbl(), "VTableTree")
      expect_gt(nrow(demo_tbl()), 0)
    }
  )
  # module_open is audited on entry.
  expect_true(any(vapply(audit$events(),
                         function(e) e$event == "module_open", logical(1))))
})
