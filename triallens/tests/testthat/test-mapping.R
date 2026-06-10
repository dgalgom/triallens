test_that("canonical TL_ columns are added where source exists", {
  data <- list(ADSL = tl_fake_adsl())
  out <- tl_apply_mapping(data, tl_test_cfg())
  expect_true(all(c("TL_TRT", "TL_SUBJID") %in% names(out$ADSL)))
  expect_equal(out$ADSL$TL_TRT, out$ADSL$TRT01A)
  expect_equal(out$ADSL$TL_SUBJID, out$ADSL$USUBJID)
})

test_that("missing source variables are skipped, not errored", {
  data <- list(ADSL = tl_fake_adsl()) # has no AVISIT
  out <- tl_apply_mapping(data, tl_test_cfg())
  expect_false("TL_VISIT" %in% names(out$ADSL))
})

test_that("treatment levels put the reference arm first", {
  lv <- tl_treatment_levels(tl_fake_adsl(), tl_test_cfg())
  expect_equal(lv[1], "Placebo")
  expect_setequal(lv, c("Placebo", "Drug"))
})

test_that("missing treatment variable errors", {
  bad <- tl_fake_adsl()
  bad$TRT01A <- NULL
  expect_error(tl_treatment_levels(bad, tl_test_cfg()), "not found")
})
