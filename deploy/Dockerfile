# syntax=docker/dockerfile:1

# ---------------------------------------------------------------------------
# TrialLens production image (multi-stage).
#
# Stage 1 (build): restore the renv-locked library and install the internal
# {triallens} package, on a Posit binary-package mirror so no source
# compilation toolchain is needed at runtime.
#
# Stage 2 (runtime): a slim image carrying only the R runtime, system
# libraries the packages link against, the restored library, and the app.
# Target image size < 2.5 GB.
# ---------------------------------------------------------------------------

ARG R_VERSION=4.4.2

# ---- Stage 1: build -------------------------------------------------------
FROM rocker/r-ver:${R_VERSION} AS build

# System libraries needed to install/run the pharmaverse + arrow + officer
# stack. Kept in the build stage; the subset needed at runtime is reinstalled
# in stage 2.
RUN apt-get update && apt-get install -y --no-install-recommends \
      libcurl4-openssl-dev libssl-dev libxml2-dev libfontconfig1-dev \
      libfreetype6-dev libpng-dev libjpeg-dev libtiff5-dev \
      libharfbuzz-dev libfribidi-dev libgit2-dev zlib1g-dev \
      libv8-dev \
    && rm -rf /var/lib/apt/lists/*

# The base image is Ubuntu 24.04 "noble"; use the matching Posit binary
# mirror so packages install as precompiled binaries (no build toolchain).
ENV RENV_CONFIG_REPOS_OVERRIDE=https://packagemanager.posit.co/cran/__linux__/noble/latest \
    RENV_PATHS_LIBRARY=/usr/local/lib/R/site-library \
    RENV_CONFIG_PAK_ENABLED=FALSE

WORKDIR /build

# Restore dependencies first (layer-cached unless renv.lock changes).
RUN R -e "install.packages('renv', repos = 'https://packagemanager.posit.co/cran/__linux__/noble/latest')"
COPY renv.lock renv.lock
RUN R -e "renv::restore(lockfile = 'renv.lock', prompt = FALSE)"

# Build and install the internal logic package into the site library.
COPY triallens/ triallens/
RUN R CMD INSTALL --no-multiarch --with-keep.source triallens

# ---- Stage 2: runtime -----------------------------------------------------
FROM rocker/r-ver:${R_VERSION} AS runtime

# Runtime-only shared libraries (no -dev headers, no compilers).
# Package names follow Ubuntu 24.04 "noble" (the rocker/r-ver:4.4.2 base),
# including the time_t64 transition renames (libcurl4t64, libssl3t64, etc.).
RUN apt-get update && apt-get install -y --no-install-recommends \
      libcurl4t64 libssl3t64 libxml2 libfontconfig1 libfreetype6 libpng16-16t64 \
      libjpeg-turbo8 libtiff6 libharfbuzz0b libfribidi0 zlib1g \
      libwebp7 libwebpmux3 libcairo2 libv8-dev \
    && rm -rf /var/lib/apt/lists/*

# Restored R library (includes triallens) from the build stage.
COPY --from=build /usr/local/lib/R/site-library /usr/local/lib/R/site-library

# Non-root runtime user; ShinyProxy launches the container per-session.
RUN useradd --create-home --uid 10001 triallens
WORKDIR /home/triallens/app

# Application sources. Demo data is bundled so the image runs out-of-the-box;
# real deployments mount a volume over /home/triallens/app/data and point
# study.yml at it.
COPY --chown=triallens:triallens app.R rhino.yml config.yml ./
COPY --chown=triallens:triallens app/ app/
COPY --chown=triallens:triallens config/ config/
COPY --chown=triallens:triallens data/ data/
COPY --chown=triallens:triallens deploy/entrypoint.sh /usr/local/bin/entrypoint.sh
RUN chmod +x /usr/local/bin/entrypoint.sh && \
    mkdir -p logs && chown triallens:triallens logs

USER triallens

# box resolves app/ modules and the internal package from the working dir.
ENV TRIALLENS_STUDY_CONFIG=config/study.yml \
    SHINY_PORT=3838 \
    SHINY_HOST=0.0.0.0

EXPOSE 3838
ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
