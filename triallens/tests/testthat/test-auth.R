test_that("user is read from HTTP_-prefixed header", {
  req <- as.environment(list(HTTP_X_SP_USERID = "carol"))
  expect_equal(tl_user_from_request(req, tl_test_cfg()), "carol")
})

test_that("user is read from a direct header name", {
  req <- as.environment(list(`X-SP-UserId` = "dave"))
  expect_equal(tl_user_from_request(req, tl_test_cfg()), "dave")
})

test_that("absent header falls back to anonymous identity", {
  expect_equal(tl_user_from_request(as.environment(list()),
                                         tl_test_cfg()), "anon")
})

test_that("null request falls back", {
  expect_equal(tl_user_from_request(NULL, tl_test_cfg()), "anon")
})

test_that("empty header value falls back", {
  req <- as.environment(list(HTTP_X_SP_USERID = ""))
  expect_equal(tl_user_from_request(req, tl_test_cfg()), "anon")
})
