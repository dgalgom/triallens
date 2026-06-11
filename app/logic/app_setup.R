box::use(
  bslib[bs_theme, bs_add_rules, font_google, font_collection],
  triallens[tl_read_config, tl_load_study, tl_apply_mapping,
            tl_validate_study],
)

#' Build a bslib theme from the study branding configuration
#'
#' Produces a professional, lightly opinionated Bootstrap 5 theme: the brand
#' colours and fonts come from `cfg$branding`, and `triallens.scss` adds the
#' visual polish (navbar gradient, card elevation, value-box and table
#' typography). Sensible defaults apply when branding keys are absent.
#'
#' @param cfg A validated TrialLens configuration list.
#'
#' @return A `bslib::bs_theme` object.
#' @export
tl_theme <- function(cfg) {
  branding <- cfg[["branding"]]
  primary <- branding[["primary_color"]] %||% "#1B5E61"
  secondary <- branding[["secondary_color"]] %||% "#C8A84B"

  base_font <- .tl_font(branding[["font_base"]], "Inter")
  heading_font <- .tl_font(branding[["font_heading"]], "Inter")
  code_font <- .tl_font(branding[["font_code"]], "JetBrains Mono")

  theme <- bs_theme(
    version = 5,
    preset = "shiny",
    primary = primary,
    secondary = secondary,
    success = "#198754",
    info = "#0d6efd",
    warning = "#cc8800",
    danger = "#dc3545",
    base_font = base_font,
    heading_font = heading_font,
    code_font = code_font,
    "navbar-bg" = primary,
    "body-color" = "#1f2933",
    "border-radius" = "0.625rem",
    "card-cap-bg" = "transparent",
    "enable-shadows" = TRUE
  )

  scss <- file.path("app", "static", "scss", "triallens.scss")
  if (file.exists(scss)) {
    theme <- bs_add_rules(theme, sass::sass_file(scss))
  }
  theme
}

# Resolve a font name to a Google web font collection with a system fallback,
# defaulting to `fallback` when the configured name is empty.
.tl_font <- function(name, fallback) {
  name <- if (is.null(name) || !nzchar(name)) fallback else name
  font_collection(
    font_google(name, local = FALSE),
    "system-ui", "-apple-system", "Segoe UI", "Helvetica Neue", "sans-serif"
  )
}

`%||%` <- function(x, y) if (is.null(x)) y else x

#' Bootstrap the application's data layer
#'
#' Reads the configuration, loads and maps the study data, and runs structural
#' validation. Returns everything the modules need, computed once at startup.
#'
#' @param config_path Path to the study configuration YAML.
#'
#' @return A list with `cfg`, `data` (mapped ADaM list), and `validation`
#'   (the `tl_validate_study` result).
#' @export
tl_bootstrap <- function(config_path = "config/study.yml") {
  cfg <- tl_read_config(config_path)
  raw <- tl_load_study(cfg)
  validation <- tl_validate_study(raw, cfg)
  data <- tl_apply_mapping(raw, cfg)
  list(cfg = cfg, data = data, validation = validation)
}
