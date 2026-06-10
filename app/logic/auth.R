#' Resolve the authenticated user from a request
#'
#' TrialLens assumes external authentication (ShinyProxy or Posit Connect),
#' which injects the authenticated user id as an HTTP header. This reads that
#' header from the Shiny request object, falling back to a configurable
#' anonymous identity for local development.
#'
#' Header names are matched case-insensitively, and the conventional `HTTP_`
#' prefix with underscores (as exposed in Rook/Shiny request environments) is
#' also checked (e.g. header "X-SP-UserId" -> "HTTP_X_SP_USERID").
#'
#' @param req A Shiny request object (an environment of HTTP headers), or NULL.
#' @param cfg A validated TrialLens configuration list providing
#'   `auth$header` and optional `auth$anonymous_fallback`.
#'
#' @return The authenticated user id as a length-one character vector.
#' @export
tl_user_from_request <- function(req, cfg) {
  auth <- cfg[["auth"]] %||% list()
  header <- auth[["header"]]
  fallback <- auth[["anonymous_fallback"]] %||% "anonymous"
  if (is.null(header) || is.null(req)) {
    return(fallback)
  }

  headers <- as.list(req)
  candidates <- c(
    header,
    paste0("HTTP_", toupper(gsub("-", "_", header)))
  )
  norm <- function(x) toupper(gsub("[-_]", "", x))
  hit <- which(norm(names(headers)) %in% norm(candidates))

  if (length(hit) == 0L) {
    return(fallback)
  }
  value <- headers[[hit[1]]]
  if (is.null(value) || !nzchar(value)) {
    return(fallback)
  }
  as.character(value)
}

`%||%` <- function(x, y) if (is.null(x)) y else x
