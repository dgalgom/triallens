#!/usr/bin/env Rscript
# Deploy the TrialLens demo to shinyapps.io.
#
# This publishes a public, client-inspectable instance of the bundled demo
# study. Run it from the project root:  Rscript deploy/shinyapps/deploy.R
#
# ---------------------------------------------------------------------------
# Prerequisites (one-time)
# ---------------------------------------------------------------------------
# 1. A shinyapps.io account: https://www.shinyapps.io
# 2. Your token + secret from the dashboard (Account -> Tokens -> Show).
#    Configure them once, locally, and NEVER commit them:
#
#      rsconnect::setAccountInfo(
#        name   = "<your-account>",
#        token  = "<token>",
#        secret = "<secret>")
#
#    Alternatively set the environment variables
#    SHINYAPPS_ACCOUNT / SHINYAPPS_TOKEN / SHINYAPPS_SECRET (this script reads
#    them if present), e.g. in CI secrets.
#
# 3. The internal {triallens} package must be installable on shinyapps.io.
#    shinyapps.io reinstalls dependencies from where they were installed
#    locally; install triallens from the public GitHub repo so the manifest
#    records a resolvable GitHub source rather than a local path:
#
#      remotes::install_github("dgalgom/triallens", subdir = "triallens")
#
#    (The package source lives in the triallens/ subdirectory of the repo, so
#    the subdir argument is required. The block below does this automatically
#    if triallens is missing.)
# ---------------------------------------------------------------------------

stopifnot(file.exists("app.R"))  # must run from the project root

needed <- c("rsconnect", "remotes")
missing <- needed[!vapply(needed, requireNamespace, logical(1),
                          quietly = TRUE)]
if (length(missing)) {
  install.packages(missing, repos = "https://cloud.r-project.org")
}

# --- account credentials (env vars override an existing rsconnect config) ---
acct  <- Sys.getenv("SHINYAPPS_ACCOUNT")
token <- Sys.getenv("SHINYAPPS_TOKEN")
secret <- Sys.getenv("SHINYAPPS_SECRET")
if (nzchar(acct) && nzchar(token) && nzchar(secret)) {
  rsconnect::setAccountInfo(name = acct, token = token, secret = secret)
}
if (nrow(rsconnect::accounts()) == 0L) {
  stop("No shinyapps.io account configured. See the header of this script.")
}

# --- ensure the internal package is installed from a resolvable source ------
if (!requireNamespace("triallens", quietly = TRUE)) {
  message("Installing triallens from GitHub (dgalgom/triallens)...")
  remotes::install_github("dgalgom/triallens", subdir = "triallens",
                          upgrade = "never")
}

# --- ensure the demo data exists so it is bundled --------------------------
if (!file.exists("data/demo/adsl.parquet")) {
  message("Generating bundled demo data...")
  source("data/demo/make_demo_data.R")
}

# --- the exact files to upload ---------------------------------------------
# Keep the bundle lean: ship the app, config, demo data, and static assets;
# exclude tests, docs, the package source (installed from GitHub), renv
# library, and VCS noise.
app_files <- c(
  "app.R",
  "rhino.yml",     # required: rhino::app() reads it at boot
  "config.yml",    # rhino app config (log level + study_config path)
  ".Rprofile",
  list.files("app", recursive = TRUE, full.names = TRUE),
  list.files("config", pattern = "\\.ya?ml$", full.names = TRUE),
  list.files("data/demo", pattern = "\\.parquet$", full.names = TRUE)
)
app_files <- app_files[file.exists(app_files)]

message("Bundling ", length(app_files), " files.")

rsconnect::deployApp(
  appName  = Sys.getenv("SHINYAPPS_APPNAME", "triallens-demo"),
  appTitle = "TrialLens - Demo Study",
  appFiles = app_files,
  forceUpdate = TRUE,
  launch.browser = FALSE
)

message("Done. The app URL is printed above and shown in your dashboard.")
