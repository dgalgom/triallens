test_that("required vars are defined per class", {
  expect_true("USUBJID" %in% tl_required_vars("ADSL"))
  expect_true("AEDECOD" %in% tl_required_vars("ADAE"))
  expect_true("CNSR" %in% tl_required_vars("ADTTE"))
  expect_error(tl_required_vars("NOPE"), "Unknown ADaM class")
})

test_that("a well-formed ADSL passes validation", {
  agent <- tl_validate_adam(tl_fake_adsl(), "ADSL")
  expect_true(tl_agent_passed(agent))
})

test_that("a missing required column fails validation", {
  bad <- tl_fake_adsl()
  bad$TRT01A <- NULL
  agent <- tl_validate_adam(bad, "ADSL")
  expect_false(tl_agent_passed(agent))
})

test_that("duplicate subjects fail ADSL distinctness", {
  dup <- tl_fake_adsl()
  dup <- rbind(dup, dup[1, ])
  agent <- tl_validate_adam(dup, "ADSL")
  expect_false(tl_agent_passed(agent))
})

test_that("tl_validate_study summarises pass/fail per dataset", {
  data <- list(
    ADSL = tl_fake_adsl(),
    ADAE = data.frame(STUDYID = "S1", USUBJID = "S1-001", AEDECOD = "X",
                      AEBODSYS = "Y", AESEV = "MILD", TRTEMFL = "Y",
                      stringsAsFactors = FALSE)
  )
  res <- tl_validate_study(data)
  expect_named(res$passed, c("ADSL", "ADAE"))
  expect_true(all(res$passed))
})
