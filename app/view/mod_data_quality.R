box::use(
  shiny[NS, moduleServer, reactive, renderUI, uiOutput, selectInput, tags,
        req],
  bslib[card, card_header, layout_sidebar, sidebar],
  bsicons[bs_icon],
  pointblank[get_agent_report],
  htmltools[as.tags],
)

#' Data Quality module UI
#'
#' Surfaces the on-boot pointblank validation report for each ADaM dataset.
#'
#' @param id Module id.
#' @param cfg Validated TrialLens configuration list.
#' @export
ui <- function(id, cfg) {
  ns <- NS(id)
  card(
    card_header(tags$span(bs_icon("clipboard2-check"), " Data Quality")),
    layout_sidebar(
      sidebar = sidebar(
        title = "Datasets",
        uiOutput(ns("dataset_picker")),
        tags$hr(),
        uiOutput(ns("status"))
      ),
      uiOutput(ns("report"))
    )
  )
}

#' Data Quality module server
#'
#' Unlike the analytic modules this consumes the pre-computed validation
#' result rather than the raw data; structural checks run once at boot.
#'
#' @param id Module id.
#' @param validation The `tl_validate_study()` result: a list with `agents`
#'   (named pointblank agents) and `passed` (named logical).
#' @param cfg Validated configuration list.
#' @param audit Audit closure `function(event, state)`.
#'
#' @return A reactive of the module's state.
#' @export
server <- function(id, validation, cfg, audit) {
  moduleServer(id, function(input, output, session) {
    audit("module_open", list())

    agents <- validation$agents
    passed <- validation$passed

    output$dataset_picker <- renderUI({
      selectInput(session$ns("dataset"), "Dataset",
                  choices = names(agents), selected = names(agents)[1])
    })

    output$status <- renderUI({
      tags$div(
        class = "d-flex flex-column gap-2",
        lapply(names(passed), function(nm) {
          ok <- isTRUE(passed[[nm]])
          tags$div(
            class = "d-flex justify-content-between align-items-center",
            tags$span(class = "fw-semibold", nm),
            tags$span(
              class = sprintf("tl-pill %s",
                              if (ok) "tl-pill-pass" else "tl-pill-fail"),
              bs_icon(if (ok) "check-circle-fill" else "x-circle-fill"),
              if (ok) "PASS" else "FAIL"
            )
          )
        })
      )
    })

    output$report <- renderUI({
      req(input$dataset)
      ag <- agents[[input$dataset]]
      req(!is.null(ag))
      audit("dq_view", list(dataset = input$dataset))
      rpt <- get_agent_report(ag, display_table = TRUE)
      as.tags(rpt)
    })

    reactive(list(module = "data_quality"))
  })
}
