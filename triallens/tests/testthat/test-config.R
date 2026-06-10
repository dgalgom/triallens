test_that("valid demo config reads and validates", {
  cfg <- tl_read_config(fixture("study.yml"), fixture("study.schema.yml"))
  expect_type(cfg, "list")
  expect_equal(cfg$study$protocol_id, "TL-001")
})

test_that("enabled modules are detected", {
  cfg <- tl_test_cfg()
  expect_setequal(tl_enabled_modules(cfg), "study_overview")
})

test_that("missing required keys are reported", {
  cfg <- tl_test_cfg()
  cfg$study$sponsor <- NULL
  schema <- yaml::read_yaml(fixture("study.schema.yml"))
  expect_error(tl_validate_config(cfg, schema), "study.sponsor")
})

test_that("invalid enum values are reported", {
  cfg <- tl_test_cfg()
  cfg$data$format <- "csv"
  schema <- yaml::read_yaml(fixture("study.schema.yml"))
  expect_error(tl_validate_config(cfg, schema), "data.format")
})

test_that("unknown module names are rejected", {
  cfg <- tl_test_cfg()
  cfg$modules$not_a_module <- list(enabled = TRUE)
  schema <- yaml::read_yaml(fixture("study.schema.yml"))
  expect_error(tl_validate_config(cfg, schema), "unknown module")
})

test_that("missing config file errors clearly", {
  expect_error(tl_read_config("nope.yml"), "not found")
})
