test_that("enabled audit writes a JSONL record", {
  cfg <- tl_test_cfg()
  ok <- tl_audit("module_open", "alice", "adverse_events",
                 list(soc = "GI"), cfg,
                 time = as.POSIXct("2026-06-10 12:00:00", tz = "UTC"))
  expect_true(ok)
  recs <- tl_read_audit(cfg$audit$path)
  expect_length(recs, 1L)
  expect_equal(recs[[1]]$user, "alice")
  expect_equal(recs[[1]]$event, "module_open")
  expect_match(recs[[1]]$ts, "^2026-06-10T12:00:00")
})

test_that("audit appends rather than overwrites", {
  cfg <- tl_test_cfg()
  tl_audit("a", "u", "m", list(), cfg)
  tl_audit("b", "u", "m", list(), cfg)
  expect_length(tl_read_audit(cfg$audit$path), 2L)
})

test_that("disabled audit writes nothing", {
  cfg <- tl_test_cfg()
  cfg$audit$enabled <- FALSE
  expect_false(tl_audit("x", "u", "m", list(), cfg))
})

test_that("reading a non-existent log returns empty list", {
  expect_equal(tl_read_audit(tempfile()), list())
})

test_that("missing path with audit enabled errors", {
  cfg <- tl_test_cfg()
  cfg$audit$path <- NULL
  expect_error(tl_audit("x", "u", "m", list(), cfg), "audit.path")
})
