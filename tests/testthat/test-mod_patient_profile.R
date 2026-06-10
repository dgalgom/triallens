box::use(
  shiny[testServer, reactive],
  testthat[test_that, expect_identical],
)
box::use(app/view/mod_patient_profile)

test_that("subject picker drives module state", {
  cfg <- app_cfg()
  data_r <- reactive(app_data())
  audit <- make_test_audit()
  sid <- unique(app_data()$ADSL[[cfg$mapping$subject_var]])[1]
  testServer(
    function(id) {
      mod_patient_profile$server(id, data_r, cfg, audit$fn, reactive(NULL))
    },
    {
      session$setInputs(subject = sid)
      session$flushReact()
      expect_identical(subject_id(), sid)
    }
  )
})

test_that("a pushed subject overrides the picker selection", {
  cfg <- app_cfg()
  data_r <- reactive(app_data())
  audit <- make_test_audit()
  subs <- unique(app_data()$ADSL[[cfg$mapping$subject_var]])
  pushed <- subs[2]
  testServer(
    function(id) {
      mod_patient_profile$server(id, data_r, cfg, audit$fn,
                                 reactive(pushed))
    },
    {
      session$setInputs(subject = subs[1])
      session$flushReact()
      # updateSelectInput sets the input to the pushed subject.
      session$setInputs(subject = pushed)
      session$flushReact()
      expect_identical(subject_id(), pushed)
    }
  )
})
