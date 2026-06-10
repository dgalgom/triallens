test_that("format extensions map correctly", {
  expect_equal(tl_format_ext("xpt"), ".xpt")
  expect_equal(tl_format_ext("parquet"), ".parquet")
  expect_equal(tl_format_ext("rds"), ".rds")
  expect_error(tl_format_ext("csv"), "Unsupported")
})

test_that("rds datasets round-trip", {
  df <- tl_fake_adsl()
  tmp <- tempfile(fileext = ".rds")
  saveRDS(df, tmp)
  back <- tl_read_dataset(tmp, "rds")
  expect_equal(nrow(back), 3L)
  expect_equal(back$USUBJID, df$USUBJID)
})

test_that("parquet datasets round-trip", {
  df <- tl_fake_adsl()
  tmp <- tempfile(fileext = ".parquet")
  arrow::write_parquet(df, tmp)
  back <- tl_read_dataset(tmp, "parquet")
  expect_s3_class(back, "data.frame")
  expect_equal(nrow(back), 3L)
})

test_that("missing files error clearly", {
  expect_error(tl_read_dataset("nope.parquet", "parquet"), "not found")
})

test_that("unsupported format errors", {
  tmp <- tempfile(fileext = ".csv")
  writeLines("a,b", tmp)
  expect_error(tl_read_dataset(tmp, "csv"), "Unsupported")
})

test_that("tl_load_study loads all configured datasets", {
  tmp <- file.path(tempdir(), "tl_demo")
  dir.create(tmp, showWarnings = FALSE)
  for (nm in c("adsl", "adae", "adlb", "advs", "adtte")) {
    arrow::write_parquet(tl_fake_adsl(), file.path(tmp, paste0(nm, ".parquet")))
  }
  cfg <- tl_test_cfg()
  cfg$data$path <- tmp
  data <- tl_load_study(cfg)
  expect_setequal(names(data), c("ADSL", "ADAE", "ADLB", "ADVS", "ADTTE"))
  expect_gt(nrow(data$ADSL), 0L)
})
