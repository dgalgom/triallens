box::use(
  shiny[NS, moduleServer, reactive, renderUI, uiOutput, renderPlot,
        plotOutput, downloadHandler, downloadButton, selectInput, tags,
        req, conditionalPanel],
  bslib[card, card_header, card_body, layout_sidebar, sidebar, navset_tab,
        nav_panel],
  rtables[build_table, basic_table, split_cols_by, split_rows_by,
          analyze, in_rows],
  ggplot2[ggplot, aes, geom_point, geom_line, geom_hline, geom_vline,
          scale_x_log10, scale_y_log10, labs, theme_minimal, facet_wrap],
  htmltools[HTML],
  triallens[tl_export_table, tl_export_plot],
)

#' Laboratory module UI
#'
#' Baseline-to-worst shift table, an optional Hy's Law eDISH scatter, and a
#' longitudinal spaghetti plot for a chosen analyte.
#'
#' @param id Module id.
#' @param cfg Validated TrialLens configuration list.
#' @export
ui <- function(id, cfg) {
  ns <- NS(id)
  edish <- isTRUE(cfg$modules$laboratory$edish)
  card(
    card_header("Laboratory"),
    layout_sidebar(
      sidebar = sidebar(
        uiOutput(ns("param_picker")),
        downloadButton(ns("dl_shift"), "Download shift table (.docx)")
      ),
      navset_tab(
        nav_panel("Shift table", uiOutput(ns("shift_table"))),
        nav_panel("Longitudinal", plotOutput(ns("spaghetti"),
                                             height = "420px")),
        if (edish) {
          nav_panel("eDISH (Hy's Law)",
                    plotOutput(ns("edish"), height = "460px"))
        }
      )
    )
  )
}

#' Laboratory module server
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
    subj_var <- cfg$mapping$subject_var

    audit("module_open", list())

    adlb <- reactive(data()[["ADLB"]])

    output$param_picker <- renderUI({
      params <- sort(unique(adlb()[["PARAMCD"]]))
      sel <- if ("ALT" %in% params) "ALT" else params[1]
      selectInput(session$ns("param"), "Analyte", choices = params,
                  selected = sel)
    })

    param_df <- reactive({
      req(input$param)
      df <- adlb()
      df[df$PARAMCD == input$param, , drop = FALSE]
    })

    # Shift table: baseline normal/abnormal index (BNRIND) x worst
    # post-baseline (ANRIND) by treatment arm.
    shift_tbl <- reactive({
      df <- param_df()
      req(nrow(df) > 0, "BNRIND" %in% names(df), "ANRIND" %in% names(df))
      df <- df[!is.na(df$BNRIND) & !is.na(df$ANRIND), , drop = FALSE]
      req(nrow(df) > 0)
      df[[trt]] <- factor(df[[trt]])
      df$BNRIND <- factor(df$BNRIND)
      df$ANRIND <- factor(df$ANRIND)
      lyt <- basic_table(show_colcounts = TRUE) |>
        split_cols_by(trt) |>
        split_rows_by("BNRIND", child_labels = "visible") |>
        analyze("ANRIND", afun = function(x) {
          tab <- table(x)
          in_rows(.list = as.list(as.numeric(tab)), .names = names(tab))
        })
      build_table(lyt, df)
    })

    output$shift_table <- renderUI({
      req(shift_tbl())
      HTML(as.character(rtables::as_html(shift_tbl())))
    })

    output$spaghetti <- renderPlot({
      df <- param_df()
      req(nrow(df) > 0, "AVISITN" %in% names(df) || "AVISIT" %in% names(df))
      xcol <- if ("AVISITN" %in% names(df)) "AVISITN" else "AVISIT"
      ggplot(df, aes(x = .data[[xcol]], y = .data$AVAL,
                     group = .data[[subj_var]])) +
        geom_line(alpha = 0.15, colour = cfg$branding$primary_color) +
        facet_wrap(stats::as.formula(paste0("~", trt))) +
        labs(x = "Visit", y = unique(df$PARAM)[1] %||% input$param) +
        theme_minimal()
    })

    # eDISH: peak ALT vs peak total bilirubin, both as multiples of ULN.
    output$edish <- renderPlot({
      df <- adlb()
      req(all(c("PARAMCD", "AVAL", "ANRHI") %in% names(df)))
      xn <- df$AVAL / df$ANRHI
      df$xuln <- xn
      peak <- function(code) {
        d <- df[df$PARAMCD == code & is.finite(df$xuln), , drop = FALSE]
        stats::aggregate(d$xuln, list(subj = d[[subj_var]]), max)
      }
      alt <- peak("ALT")
      bili <- peak("BILI")
      req(nrow(alt) > 0, nrow(bili) > 0)
      m <- merge(alt, bili, by = "subj")
      names(m) <- c("subj", "alt_uln", "bili_uln")
      ggplot(m, aes(x = .data$alt_uln, y = .data$bili_uln)) +
        geom_hline(yintercept = 2, linetype = "dashed") +
        geom_vline(xintercept = 3, linetype = "dashed") +
        geom_point(alpha = 0.6, colour = cfg$branding$secondary_color) +
        scale_x_log10() +
        scale_y_log10() +
        labs(x = "Peak ALT (xULN)", y = "Peak total bilirubin (xULN)",
             title = "eDISH - Hy's Law quadrants") +
        theme_minimal()
    })

    output$dl_shift <- downloadHandler(
      filename = function() "lab_shift.docx",
      content = function(file) {
        audit("export", list(output = "lab_shift.docx", param = input$param))
        tl_export_table(shift_tbl(), file, format = "docx",
                        title = sprintf("Shift table: %s", input$param))
      }
    )

    reactive(list(module = "laboratory"))
  })
}

`%||%` <- function(x, y) if (is.null(x)) y else x
