# Activate renv only when its library is present (local/dev). On hosts that
# rebuild dependencies themselves (e.g. shinyapps.io) the renv library is
# absent, so we skip activation and rely on the platform-installed packages.
if (file.exists("renv/activate.R") && dir.exists("renv/library")) {
  source("renv/activate.R")
}

# box modules (rhino) resolve `app/...` imports relative to the app root.
options(box.path = getwd())
