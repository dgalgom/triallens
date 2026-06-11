box::use(
  shiny[NS, moduleServer, reactive, reactiveValues, renderUI, uiOutput,
        downloadHandler, downloadButton, tags, req],
  bslib[card, card_header, card_body, layout_columns, value_box],
  bsicons[bs_icon],
  rtables[build_table, basic_table, split_cols_by, add_overall_col],
  tern[analyze_vars],
  htmltools[HTML],
  triallens[tl_export_table],
)

#' Study Overview module UI
#'
#' Enrollment / disposition summary and a tern demographics table.
#'
#' @param id Module id.
#' @param cfg Validated TrialLens configuration list.
#' @export
ui <- function(id, cfg) {
  ns <- NS(id)
  tags$div(
    layout_columns(
      fill = FALSE,
      value_box(
        title = "Subjects (ITT/Safety)", value = uiOutput(ns("n_subj")),
        showcase = bs_icon("people-fill"), theme = "primary"
      ),
      value_box(
        title = "Treatment arms", value = uiOutput(ns("n_arms")),
        showcase = bs_icon("diagram-3-fill"), theme = "secondary"
      ),
      value_box(
        title = "Completed", value = uiOutput(ns("n_complete")),
        showcase = bs_icon("check2-circle"), theme = "success"
      )
    ),
    card(
      card_header(
        tags$span(bs_icon("table"), " Demographics"),
        downloadButton(ns("dl_demo"), "Word (.docx)",
                       class = "btn-sm btn-outline-secondary float-end"),
        class = "d-flex justify-content-between align-items-center"
      ),
      card_body(uiOutput(ns("demo_table")))
    )
  )
}

#' Study Overview module server
#'
#' @param id Module id.
#' @param data Reactive returning the named list of ADaM data frames.
#' @param cfg Validated configuration list.
#' @param audit Audit closure `function(event, state)`.
#'
#' @return A reactive of the module's state (no cross-links emitted here).
#' @export
server <- function(id, data, cfg, audit) {
  moduleServer(id, function(input, output, session) {
    adsl <- reactive(data()[["ADSL"]])

    audit("module_open", list())

    demo_tbl <- reactive({
      df <- adsl()
      vars <- intersect(c("AGE", "SEX", "RACE", "AGEGR1"), names(df))
      # tern's analyze_vars requires factors for categorical variables.
      trt <- cfg$mapping$treatment_var
      for (v in c(vars, trt)) {
        if (is.character(df[[v]])) df[[v]] <- factor(df[[v]])
      }
      lyt <- basic_table(show_colcounts = TRUE) |>
        split_cols_by(trt) |>
        add_overall_col("All") |>
        analyze_vars(vars = vars)
      build_table(lyt, df)
    })

    output$n_subj <- renderUI(tags$span(nrow(adsl())))
    output$n_arms <- renderUI(
      tags$span(length(unique(adsl()[[cfg$mapping$treatment_var]])))
    )
    output$n_complete <- renderUI({
      df <- adsl()
      n <- if ("EOSSTT" %in% names(df)) {
        sum(df$EOSSTT == "COMPLETED", na.rm = TRUE)
      } else {
        NA_integer_
      }
      tags$span(n)
    })

    output$demo_table <- renderUI({
      req(demo_tbl())
      HTML(as.character(rtables::as_html(demo_tbl())))
    })

    output$dl_demo <- downloadHandler(
      filename = function() "demographics.docx",
      content = function(file) {
        audit("export", list(output = "demographics.docx"))
        tl_export_table(demo_tbl(), file, format = "docx",
                        title = "Demographics")
      }
    )

    reactive(list(module = "study_overview"))
  })
}
