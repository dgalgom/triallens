make_tbl <- function() {
  l <- rtables::basic_table() |>
    rtables::split_cols_by("SEX") |>
    rtables::analyze("AGE", afun = function(x) rtables::rcell(mean(x), format = "xx.x"))
  rtables::build_table(l, tl_fake_adsl())
}

test_that("table exports to docx", {
  skip_if_not_installed("officer")
  skip_if_not_installed("flextable")
  f <- tempfile(fileext = ".docx")
  out <- tl_export_table(make_tbl(), f, title = "Demo")
  expect_true(file.exists(out))
  expect_gt(file.info(out)$size, 0)
})

test_that("table exports to pdf", {
  f <- tempfile(fileext = ".pdf")
  out <- tl_export_table(make_tbl(), f)
  expect_true(file.exists(out))
  expect_gt(file.info(out)$size, 0)
})

test_that("unsupported table format errors", {
  f <- tempfile(fileext = ".xlsx")
  expect_error(tl_export_table(make_tbl(), f), "should be one of")
})

test_that("plot exports to png and svg", {
  p <- ggplot2::ggplot(tl_fake_adsl(), ggplot2::aes(AGE)) +
    ggplot2::geom_histogram(bins = 3)
  png <- tl_export_plot(p, tempfile(fileext = ".png"))
  svg <- tl_export_plot(p, tempfile(fileext = ".svg"))
  expect_true(file.exists(png))
  expect_true(file.exists(svg))
})
