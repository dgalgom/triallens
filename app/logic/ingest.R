box::use(
  haven[read_xpt],
  arrow[read_parquet],
  tools[file_path_sans_ext],
)

#' Read a single ADaM dataset from disk
#'
#' Supports SAS transport (`.xpt` via haven), Parquet (via arrow), and native
#' R serialization (`.rds`). Labelled columns from `.xpt` are preserved.
#'
#' @param path Full path to the dataset file (including extension).
#' @param format One of "xpt", "parquet", or "rds".
#'
#' @return A data frame.
#' @export
tl_read_dataset <- function(path, format) {
  if (!file.exists(path)) {
    stop(sprintf("Dataset file not found: '%s'", path), call. = FALSE)
  }
  df <- switch(format,
    xpt = read_xpt(path),
    parquet = as.data.frame(read_parquet(path)),
    rds = readRDS(path),
    stop(sprintf("Unsupported data format: '%s'", format), call. = FALSE)
  )
  as.data.frame(df)
}

#' Load all configured ADaM datasets for a study
#'
#' Resolves each dataset's path from `cfg$data` (directory + filename +
#' format-derived extension) and reads it into a named list keyed by ADaM
#' class (ADSL, ADAE, ADLB, ADVS, ADTTE).
#'
#' @param cfg A validated TrialLens configuration list.
#'
#' @return A named list of data frames, one per configured dataset class.
#' @export
tl_load_study <- function(cfg) {
  format <- cfg[["data"]][["format"]]
  dir <- cfg[["data"]][["path"]]
  ext <- tl_format_ext(format)
  datasets <- cfg[["data"]][["datasets"]]

  out <- lapply(names(datasets), function(class) {
    fname <- paste0(datasets[[class]], ext)
    tl_read_dataset(file.path(dir, fname), format)
  })
  names(out) <- names(datasets)
  out
}

#' Map a data format to its file extension
#'
#' @param format One of "xpt", "parquet", or "rds".
#'
#' @return The file extension including the leading dot.
#' @export
tl_format_ext <- function(format) {
  switch(format,
    xpt = ".xpt",
    parquet = ".parquet",
    rds = ".rds",
    stop(sprintf("Unsupported data format: '%s'", format), call. = FALSE)
  )
}
