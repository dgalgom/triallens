# Coverage gate. The analytic logic lives in the internal {triallens} package
# (covr instruments it natively); the Shiny modules are exercised by the
# testthat suite under tests/testthat. We report package coverage and fail the
# build below the 85% threshold mandated by the quality gates.

suppressWarnings(suppressMessages(library(covr)))

threshold <- 85

cov <- covr::package_coverage("triallens", quiet = TRUE)
pct <- covr::percent_coverage(cov)
cat(sprintf("triallens package coverage: %.1f%%\n", pct))
print(covr::coverage_to_list(cov)$filecoverage)

if (pct < threshold) {
  stop(sprintf("Coverage %.1f%% is below the %d%% gate.", pct, threshold),
       call. = FALSE)
}
cat(sprintf("Coverage gate passed (>= %d%%).\n", threshold))
