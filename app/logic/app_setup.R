box::use(
  bslib[bs_theme],
  triallens[tl_read_config, tl_load_study, tl_apply_mapping,
            tl_validate_study],
)

#' Build a bslib theme from the study branding configuration
#'
#' @param cfg A validated TrialLens configuration list.
#'
#' @return A `bslib::bs_theme` object.
#' @export
tl_theme <- function(cfg) {
  branding <- cfg[["branding"]]
  args <- list(
    version = 5,
    primary = branding[["primary_color"]],
    secondary = branding[["secondary_color"]]
  )
  font <- branding[["font_base"]]
  if (!is.null(font) && nzchar(font)) {
    args[["base_font"]] <- bslib::font_google(font, local = FALSE)
  }
  do.call(bs_theme, args)
}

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
