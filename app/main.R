box::use(
  shiny[moduleServer, NS, reactive, reactiveVal, tags, observe,
        getDefaultReactiveDomain],
  bslib[page_navbar, nav_panel, nav_spacer, nav_item, input_dark_mode],
  bsicons[bs_icon],
  config,
  triallens[tl_user_from_request, tl_audit],
)

box::use(
  app/logic/app_setup[tl_theme, tl_bootstrap],
  app/view/mod_study_overview,
  app/view/mod_adverse_events,
  app/view/mod_laboratory,
  app/view/mod_time_to_event,
  app/view/mod_patient_profile,
  app/view/mod_data_quality,
)

# Registry mapping module config names to their UI/server and label.
.modules <- function() {
  list(
    study_overview = list(
      label = "Study Overview", icon = "clipboard-data",
      ui = mod_study_overview$ui, server = mod_study_overview$server
    ),
    adverse_events = list(
      label = "Adverse Events", icon = "exclamation-triangle",
      ui = mod_adverse_events$ui, server = mod_adverse_events$server
    ),
    laboratory = list(
      label = "Laboratory", icon = "droplet",
      ui = mod_laboratory$ui, server = mod_laboratory$server
    ),
    time_to_event = list(
      label = "Time-to-Event", icon = "graph-up",
      ui = mod_time_to_event$ui, server = mod_time_to_event$server
    ),
    patient_profile = list(
      label = "Patient Profile", icon = "person-vcard",
      ui = mod_patient_profile$ui, server = mod_patient_profile$server
    ),
    data_quality = list(
      label = "Data Quality", icon = "clipboard-check",
      ui = mod_data_quality$ui, server = mod_data_quality$server
    )
  )
}

# Compute the bootstrap once at app load (shared across sessions).
.boot <- tl_bootstrap(config$get("study_config"))

#' @export
ui <- function(id) {
  ns <- NS(id)
  cfg <- .boot$cfg
  registry <- .modules()
  enabled <- names(registry)[vapply(
    names(registry),
    function(m) isTRUE(cfg$modules[[m]]$enabled),
    logical(1)
  )]

  panels <- lapply(enabled, function(m) {
    nav_panel(
      title = registry[[m]]$label,
      icon = bs_icon(registry[[m]]$icon),
      registry[[m]]$ui(ns(m), cfg)
    )
  })

  do.call(page_navbar, c(
    list(
      title = .brand(cfg),
      window_title = sprintf("%s — TrialLens", cfg$study$name),
      theme = tl_theme(cfg),
      id = ns("nav"),
      fillable = TRUE
    ),
    panels,
    list(
      nav_spacer(),
      nav_item(tags$span(
        class = "navbar-text",
        sprintf("%s \u00b7 %s", cfg$study$protocol_id, cfg$study$sponsor)
      )),
      nav_item(input_dark_mode(id = ns("dark_mode"), mode = "light"))
    )
  ))
}

# Navbar brand: optional logo image plus the study name. The logo path in
# config is relative to the project root (e.g. "app/static/logo.svg"); rhino
# serves "app/static/<f>" at "/static/<f>".
.brand <- function(cfg) {
  logo <- cfg$branding$logo
  name <- cfg$study$name
  if (!is.null(logo) && nzchar(logo) && file.exists(logo)) {
    tags$span(
      class = "d-inline-flex align-items-center gap-2",
      tags$img(src = sub("^app/", "", logo), height = "26",
               alt = cfg$study$sponsor, class = "tl-brand-logo"),
      tags$span(name)
    )
  } else {
    tags$span(
      class = "d-inline-flex align-items-center gap-2",
      bs_icon("clipboard2-pulse"), tags$span(name)
    )
  }
}

#' @export
server <- function(id) {
  moduleServer(id, function(input, output, session) {
    cfg <- .boot$cfg
    registry <- .modules()

    user <- tl_user_from_request(
      session$request %||% NULL, cfg
    )

    # Shared reactive data; pure (modules never re-read files).
    data <- reactive(.boot$data)

    # Cross-module link: a subject selected in AE drill-down flows to the
    # patient profile module.
    selected_subject <- reactiveVal(NULL)

    # Per-module audit closure: records actions with user + module context.
    make_audit <- function(module) {
      function(event, state = list()) {
        tl_audit(event = event, user = user, module = module,
                 state = state, cfg = cfg)
      }
    }

    enabled <- names(registry)[vapply(
      names(registry),
      function(m) isTRUE(cfg$modules[[m]]$enabled),
      logical(1)
    )]

    for (m in enabled) {
      audit <- make_audit(m)
      if (m == "data_quality") {
        registry[[m]]$server(m, validation = .boot$validation, cfg = cfg,
                             audit = audit)
      } else if (m == "adverse_events") {
        state <- registry[[m]]$server(m, data = data, cfg = cfg,
                                      audit = audit)
        observe({
          subj <- state()$selected_subject
          if (!is.null(subj)) selected_subject(subj)
        })
      } else if (m == "patient_profile") {
        registry[[m]]$server(m, data = data, cfg = cfg, audit = audit,
                             selected_subject = selected_subject)
      } else {
        registry[[m]]$server(m, data = data, cfg = cfg, audit = audit)
      }
    }
  })
}

`%||%` <- function(x, y) if (is.null(x)) y else x
