box::use(
  shiny[NS, moduleServer, reactive, renderPlot, plotOutput, renderUI,
        uiOutput, selectInput, tags, req, observeEvent, updateSelectInput],
  bslib[card, card_header, card_body, layout_sidebar, sidebar],
  ggplot2[ggplot, aes, geom_segment, geom_point, labs, theme_minimal,
          scale_colour_manual],
)

#' Patient Profile module UI
#'
#' Single-subject adverse-event timeline. The subject can be chosen directly
#' or pushed in from the Adverse Events drill-down.
#'
#' @param id Module id.
#' @param cfg Validated TrialLens configuration list.
#' @export
ui <- function(id, cfg) {
  ns <- NS(id)
  card(
    card_header("Patient Profile"),
    layout_sidebar(
      sidebar = sidebar(uiOutput(ns("subject_picker"))),
      card_body(
        uiOutput(ns("subject_meta")),
        plotOutput(ns("timeline"), height = "460px")
      )
    )
  )
}

#' Patient Profile module server
#'
#' @param id Module id.
#' @param data Reactive returning the named list of ADaM data frames.
#' @param cfg Validated configuration list.
#' @param audit Audit closure `function(event, state)`.
#' @param selected_subject Reactive carrying a subject id selected elsewhere
#'   (e.g. the AE drill-down). `NULL` when none.
#'
#' @return A reactive of the module's state.
#' @export
server <- function(id, data, cfg, audit, selected_subject) {
  moduleServer(id, function(input, output, session) {
    subj_var <- cfg$mapping$subject_var
    trt <- cfg$mapping$treatment_var

    audit("module_open", list())

    adsl <- reactive(data()[["ADSL"]])
    adae <- reactive(data()[["ADAE"]])

    output$subject_picker <- renderUI({
      subs <- sort(unique(adsl()[[subj_var]]))
      selectInput(session$ns("subject"), "Subject", choices = subs,
                  selected = subs[1])
    })

    # When a subject is pushed from the AE module, sync the picker.
    observeEvent(selected_subject(), {
      subj <- selected_subject()
      if (!is.null(subj)) {
        updateSelectInput(session, "subject", selected = subj)
        audit("profile_linked", list(subject = subj))
      }
    })

    subject_id <- reactive(input$subject)

    output$subject_meta <- renderUI({
      req(subject_id())
      row <- adsl()[adsl()[[subj_var]] == subject_id(), , drop = FALSE]
      req(nrow(row) == 1)
      fields <- intersect(c("AGE", "SEX", "RACE", trt), names(row))
      tags$dl(
        lapply(fields, function(f) {
          tags$div(tags$dt(f), tags$dd(as.character(row[[f]][1])))
        })
      )
    })

    output$timeline <- renderPlot({
      req(subject_id())
      ae <- adae()
      ae <- ae[ae[[subj_var]] == subject_id(), , drop = FALSE]
      req(nrow(ae) > 0, all(c("ASTDY", "AEDECOD") %in% names(ae)))
      end_col <- if ("AENDY" %in% names(ae)) "AENDY" else "ASTDY"
      ae$.end <- ae[[end_col]]
      ae$.end[is.na(ae$.end)] <- ae$ASTDY[is.na(ae$.end)]
      ae$.sev <- if ("AESEV" %in% names(ae)) ae$AESEV else "NA"
      ae <- ae[order(ae$ASTDY), , drop = FALSE]
      ae$.y <- seq_len(nrow(ae))
      sev_cols <- c(MILD = "#7FB069", MODERATE = "#E6AA68",
                    SEVERE = "#C1666B", `NA` = "#999999")
      ggplot(ae, aes(y = .data$.y, colour = .data$.sev)) +
        geom_segment(aes(x = .data$ASTDY, xend = .data$.end,
                         yend = .data$.y), linewidth = 2) +
        geom_point(aes(x = .data$ASTDY), size = 2) +
        scale_colour_manual(values = sev_cols, name = "Severity") +
        labs(x = "Study day", y = "Adverse event",
             title = sprintf("AE timeline: %s", subject_id())) +
        theme_minimal()
    })

    reactive(list(module = "patient_profile", subject = subject_id()))
  })
}
