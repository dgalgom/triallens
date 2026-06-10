box::use(
  yaml[read_yaml],
)

#' Read and validate a TrialLens study configuration
#'
#' Reads the per-client `study.yml`, validates it against the bundled schema,
#' and returns the configuration as a nested list. The app boots against a new
#' study with only this file changing.
#'
#' @param path Path to the study configuration YAML file.
#' @param schema_path Path to the schema YAML used for validation.
#'
#' @return A validated configuration list.
#' @export
tl_read_config <- function(path = "config/study.yml",
                           schema_path = "config/study.schema.yml") {
  if (!file.exists(path)) {
    stop(sprintf("Config file not found: '%s'", path), call. = FALSE)
  }
  cfg <- read_yaml(path)
  schema <- read_yaml(schema_path)
  tl_validate_config(cfg, schema)
}

#' Validate a configuration list against a schema
#'
#' Fails fast with an actionable message listing every problem found, rather
#' than stopping at the first error.
#'
#' @param cfg Configuration list (as read from `study.yml`).
#' @param schema Schema list (as read from `study.schema.yml`).
#'
#' @return The configuration list, invisibly, if valid; otherwise stops.
#' @export
tl_validate_config <- function(cfg, schema) {
  errors <- character(0)
  errors <- c(errors, .tl_check_node(cfg, schema, path = ""))

  known <- names(schema[["fields"]][["modules"]][["fields"]])
  unknown <- setdiff(names(cfg[["modules"]] %||% list()), known)
  if (length(unknown) > 0L) {
    errors <- c(errors, sprintf(
      "modules: unknown module(s): %s", paste(unknown, collapse = ", ")
    ))
  }

  if (length(errors) > 0L) {
    stop(
      "Invalid study configuration:\n",
      paste0("  - ", errors, collapse = "\n"),
      call. = FALSE
    )
  }
  invisible(cfg)
}

#' Return the names of enabled modules
#'
#' @param cfg Configuration list.
#'
#' @return Character vector of enabled module names.
#' @export
tl_enabled_modules <- function(cfg) {
  mods <- cfg[["modules"]] %||% list()
  is_on <- vapply(
    mods,
    function(m) isTRUE(m[["enabled"]]),
    logical(1)
  )
  names(mods)[is_on]
}

# Recursive schema check. Supports a small schema dialect:
#   type: list|string|numeric|logical|enum
#   required: TRUE/FALSE
#   values: <for enum>
#   fields: <named list of child specs for type list>
.tl_check_node <- function(value, spec, path) {
  errors <- character(0)
  fields <- spec[["fields"]]
  if (is.null(fields)) {
    return(.tl_check_leaf(value, spec, path))
  }
  for (key in names(fields)) {
    child_spec <- fields[[key]]
    child_path <- if (nzchar(path)) paste0(path, ".", key) else key
    present <- !is.null(value) && key %in% names(value)
    if (!present) {
      if (isTRUE(child_spec[["required"]])) {
        errors <- c(errors, sprintf("%s: required key missing", child_path))
      }
      next
    }
    errors <- c(errors, .tl_check_node(value[[key]], child_spec, child_path))
  }
  errors
}

.tl_check_leaf <- function(value, spec, path) {
  type <- spec[["type"]] %||% "any"
  ok <- switch(type,
    string = is.character(value) && length(value) == 1L,
    numeric = is.numeric(value) && length(value) == 1L,
    logical = is.logical(value) && length(value) == 1L,
    enum = is.character(value) && length(value) == 1L &&
      value %in% spec[["values"]],
    list = is.list(value),
    character_vector = is.character(value),
    any = TRUE,
    TRUE
  )
  if (ok) {
    return(character(0))
  }
  if (type == "enum") {
    return(sprintf(
      "%s: must be one of {%s}, got '%s'",
      path, paste(spec[["values"]], collapse = ", "),
      paste(value, collapse = ", ")
    ))
  }
  sprintf("%s: expected %s, got %s", path, type, class(value)[1])
}

`%||%` <- function(x, y) if (is.null(x)) y else x
