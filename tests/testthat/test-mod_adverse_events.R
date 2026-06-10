box::use(
  shiny[testServer, reactive],
  testthat[test_that, expect_s4_class, expect_gt, expect_true, expect_null,
           expect_identical],
)
box::use(app/view/mod_adverse_events)

test_that("AE summary table and risk frame build under default filters", {
  cfg <- app_cfg()
  data_r <- reactive(app_data())
  audit <- make_test_audit()
  testServer(
    function(id) mod_adverse_events$server(id, data_r, cfg, audit$fn),
    {
      session$setInputs(
        severity = c("MILD", "MODERATE", "SEVERE"),
        relatedness = "All", soc = "All", drill_subject = "(none)"
      )
      session$flushReact()
      expect_s4_class(ae_tbl(), "VTableTree")
      expect_gt(nrow(risk_df()), 0)
      # No subject pushed when drill-down is "(none)".
      expect_null(session$returned()$selected_subject)
    }
  )
})

test_that("severity filter shrinks the AE row set", {
  cfg <- app_cfg()
  data_r <- reactive(app_data())
  audit <- make_test_audit()
  testServer(
    function(id) mod_adverse_events$server(id, data_r, cfg, audit$fn),
    {
      session$setInputs(severity = c("MILD", "MODERATE", "SEVERE"),
                        relatedness = "All", soc = "All",
                        drill_subject = "(none)")
      session$flushReact()
      n_all <- nrow(ae_filtered())
      session$setInputs(severity = "SEVERE")
      session$flushReact()
      expect_true(nrow(ae_filtered()) <= n_all)
    }
  )
})

test_that("drill-down selection flows to module state", {
  cfg <- app_cfg()
  data_r <- reactive(app_data())
  audit <- make_test_audit()
  subj <- app_data()$ADAE[[cfg$mapping$subject_var]][1]
  testServer(
    function(id) mod_adverse_events$server(id, data_r, cfg, audit$fn),
    {
      session$setInputs(severity = c("MILD", "MODERATE", "SEVERE"),
                        relatedness = "All", soc = "All",
                        drill_subject = subj)
      session$flushReact()
      expect_identical(session$returned()$selected_subject, subj)
    }
  )
})
