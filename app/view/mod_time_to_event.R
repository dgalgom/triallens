box::use(
  shiny[NS, moduleServer, reactive, renderPlot, plotOutput, downloadHandler,
        downloadButton, selectInput, tags, req],
  bslib[card, card_header, layout_sidebar, sidebar],
  ggsurvfit[survfit2, ggsurvfit, add_confidence_interval, add_risktable,
            add_censor_mark],
  survival[Surv],
  ggplot2[labs],
  stats[as.formula],
  triallens[tl_export_plot],
)

#' Time-to-Event module UI
#'
#' Kaplan-Meier curve with confidence band and risk table, optionally
#' stratified by an ADSL variable configured in `modules.time_to_event.strata`.
#'
#' @param id Module id.
#' @param cfg Validated TrialLens configuration list.
#' @export
ui <- function(id, cfg) {
  ns <- NS(id)
  strata <- cfg$modules$time_to_event$strata %||% character(0)
  card(
    card_header("Time-to-Event"),
    layout_sidebar(
      sidebar = sidebar(
        selectInput(ns("strata"), "Stratify by",
                    choices = c("(none)", strata), selected = "(none)"),
        downloadButton(ns("dl_km"), "Download plot (.png)")
      ),
      plotOutput(ns("km"), height = "520px")
    )
  )
}

#' Time-to-Event module server
#'
#' @param id Module id.
#' @param data Reactive returning the named list of ADaM data frames.
#' @param cfg Validated configuration list.
#' @param audit Audit closure `function(event, state)`.
#'
#' @return A reactive of the module's state.
#' @export
server <- function(id, data, cfg, audit) {
  moduleServer(id, function(input, output, session) {
    trt <- cfg$mapping$treatment_var

    audit("module_open", list())

    adtte <- reactive(data()[["ADTTE"]])

    km_fit <- reactive({
      df <- adtte()
      req(all(c("AVAL", "CNSR") %in% names(df)))
      # CDISC convention: CNSR == 1 censored, 0 event.
      df$.event <- 1 - df$CNSR
      rhs <- trt
      strata <- input$strata
      if (!is.null(strata) && !identical(strata, "(none)") &&
            strata %in% names(df)) {
        rhs <- paste(trt, strata, sep = " + ")
      }
      fml <- as.formula(sprintf("Surv(AVAL, .event) ~ %s", rhs))
      survfit2(fml, data = df)
    })

    output$km <- renderPlot({
      ggsurvfit(km_fit()) +
        add_confidence_interval() +
        add_censor_mark() +
        add_risktable() +
        labs(x = "Time (days)", y = "Event-free probability")
    })

    output$dl_km <- downloadHandler(
      filename = function() "km_curve.png",
      content = function(file) {
        audit("export", list(output = "km_curve.png",
                             strata = input$strata %||% "(none)"))
        p <- ggsurvfit(km_fit()) +
          add_confidence_interval() +
          add_risktable() +
          labs(x = "Time (days)", y = "Event-free probability")
        tl_export_plot(p, file, format = "png", width = 9, height = 6)
      }
    )

    reactive(list(module = "time_to_event"))
  })
}

`%||%` <- function(x, y) if (is.null(x)) y else x
