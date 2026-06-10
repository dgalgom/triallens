#' Null-coalescing helper
#'
#' Returns `x` unless it is `NULL`, in which case it returns `y`.
#'
#' @param x,y Values; `y` is the fallback used when `x` is `NULL`.
#'
#' @return `x` if not `NULL`, otherwise `y`.
#' @keywords internal
#' @name grapes-or-or-grapes
`%||%` <- function(x, y) if (is.null(x)) y else x
