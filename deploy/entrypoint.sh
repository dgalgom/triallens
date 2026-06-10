#!/usr/bin/env bash
# TrialLens container entrypoint.
#
# Generates the demo Parquet data if it is absent (so a freshly-built image is
# runnable with no volume mounted), then launches the Shiny app bound to all
# interfaces on the configured port. ShinyProxy proxies to this port.
set -euo pipefail

PORT="${SHINY_PORT:-3838}"
HOST="${SHINY_HOST:-0.0.0.0}"
CONFIG="${TRIALLENS_STUDY_CONFIG:-config/study.yml}"

# Bundle demo data on first run if the configured dataset directory is empty.
if [ ! -f "data/demo/adsl.parquet" ]; then
  echo "[entrypoint] Generating bundled demo data..."
  Rscript --vanilla data/demo/make_demo_data.R || {
    echo "[entrypoint] WARNING: demo data generation failed; expecting a mounted dataset." >&2
  }
fi

echo "[entrypoint] Starting TrialLens on ${HOST}:${PORT} (config: ${CONFIG})"
exec Rscript --vanilla -e \
  "options(box.path = getwd()); shiny::runApp('app.R', host = '${HOST}', port = ${PORT})"
