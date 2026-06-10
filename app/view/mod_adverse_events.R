box::use(
  shiny[NS, moduleServer, reactive, reactiveVal, renderUI, uiOutput,
        renderPlot, plotOutput, downloadHandler, downloadButton,
        selectInput, checkboxGroupInput, tags, req, observeEvent, isolate],
  bslib[card, card_header, card_body, layout_columns, layout_sidebar, sidebar],
  rtables[build_table, basic_table, split_cols_by, add_overall_col,
          split_rows_by],
  tern[count_occurrences],
  ggplot2[ggplot, aes, geom_point, geom_vline, scale_x_log10, labs,
          theme_minimal, geom_text],
  htmltools[HTML],
  stats[fisher.test],
  triallens[tl_export_table, tl_export_plot],
)

#' Adverse Events module UI
#'
#' AE summary by SOC/PT with severity and relatedness filters, an AE risk
#' (volcano-style) plot comparing the active arm to a reference arm, and a
#' subject drill-down that cross-links to the Patient Profile module.
#'
#' @param id Module id.
#' @param cfg Validated TrialLens configuration list.
#' @export
ui <- function(id, cfg) {
  ns <- NS(id)
  card(
    card_header("Adverse Events"),
    layout_sidebar(
      sidebar = sidebar(
        checkboxGroupInput(
          ns("severity"), "Severity",
          choices = c("MILD", "MODERATE", "SEVERE"),
          selected = c("MILD", "MODERATE", "SEVERE")
        ),
        selectInput(
          ns("relatedness"), "Relatedness",
          choices = c("All", "Related only"), selected = "All"
        ),
        uiOutput(ns("soc_picker")),
        downloadButton(ns("dl_ae"), "Download table (.docx)")
      ),
      layout_columns(
        col_widths = c(7, 5),
        card(
          card_header("AE summary by SOC / Preferred Term"),
          uiOutput(ns("ae_table"))
        ),
        card(
          card_header("AE risk vs reference arm"),
          plotOutput(ns("risk_plot"), height = "360px"),
          uiOutput(ns("subject_panel"))
        )
      )
    )
  )
}

#' Adverse Events module server
#'
#' @param id Module id.
#' @param data Reactive returning the named list of ADaM data frames.
#' @param cfg Validated configuration list.
#' @param audit Audit closure `function(event, state)`.
#'
#' @return A reactive list whose `selected_subject` element carries the
#'   subject id chosen in the drill-down (consumed by `main.R` to drive the
#'   Patient Profile module). `NULL` when none is selected.
#' @export
server <- function(id, data, cfg, audit) {
  moduleServer(id, function(input, output, session) {
    trt <- cfg$mapping$treatment_var
    subj_var <- cfg$mapping$subject_var
    risk_ref <- cfg$modules$adverse_events$risk_ref %||% cfg$mapping$treatment_ref
    pop_flag <- cfg$flags$analysis_population

    audit("module_open", list())

    adae <- reactive(data()[["ADAE"]])
    adsl <- reactive(data()[["ADSL"]])

    # Severity/relatedness/SOC-filtered AE rows.
    ae_filtered <- reactive({
      df <- adae()
      if ("AESEV" %in% names(df) && length(input$severity)) {
        df <- df[df$AESEV %in% input$severity, , drop = FALSE]
      }
      if (identical(input$relatedness, "Related only") &&
            "AEREL" %in% names(df)) {
        df <- df[!is.na(df$AEREL) & df$AEREL != "NONE" &
                   df$AEREL != "NOT RELATED", , drop = FALSE]
      }
      soc <- input$soc
      if (!is.null(soc) && !identical(soc, "All") && "AEBODSYS" %in% names(df)) {
        df <- df[df$AEBODSYS == soc, , drop = FALSE]
      }
      df
    })

    output$soc_picker <- renderUI({
      socs <- sort(unique(adae()[["AEBODSYS"]]))
      selectInput(session$ns("soc"), "System organ class",
                  choices = c("All", socs), selected = "All")
    })

    ae_tbl <- reactive({
      df <- ae_filtered()
      req(nrow(df) > 0)
      df[[trt]] <- factor(df[[trt]])
      df$AEDECOD <- as.character(df$AEDECOD)
      lyt <- basic_table(show_colcounts = TRUE) |>
        split_cols_by(trt) |>
        add_overall_col("All") |>
        split_rows_by("AEBODSYS", child_labels = "visible") |>
        count_occurrences(vars = "AEDECOD")
      build_table(lyt, df, alt_counts_df = adsl())
    })

    output$ae_table <- renderUI({
      req(ae_tbl())
      HTML(as.character(rtables::as_html(ae_tbl())))
    })

    # AE risk: per preferred term, incidence in active vs reference arm with a
    # Fisher exact p-value. Active arm = any arm that is not the reference.
    risk_df <- reactive({
      ae <- ae_filtered()
      sl <- adsl()
      req(nrow(ae) > 0)
      sl_act <- sl[sl[[trt]] != risk_ref, , drop = FALSE]
      sl_ref <- sl[sl[[trt]] == risk_ref, , drop = FALSE]
      n_act <- nrow(sl_act)
      n_ref <- nrow(sl_ref)
      req(n_act > 0, n_ref > 0)
      act_subj <- sl_act[[subj_var]]
      ref_subj <- sl_ref[[subj_var]]
      pts <- unique(ae$AEDECOD)
      rows <- lapply(pts, function(pt) {
        s <- ae[[subj_var]][ae$AEDECOD == pt]
        a <- length(intersect(unique(s), act_subj))
        r <- length(intersect(unique(s), ref_subj))
        ft <- suppressWarnings(fisher.test(
          matrix(c(a, n_act - a, r, n_ref - r), nrow = 2)
        ))
        data.frame(
          pt = pt,
          inc_act = a / n_act,
          inc_ref = r / n_ref,
          risk_ratio = ((a + 0.5) / n_act) / ((r + 0.5) / n_ref),
          p = ft$p.value,
          stringsAsFactors = FALSE
        )
      })
      out <- do.call(rbind, rows)
      out$neg_log10_p <- -log10(out$p)
      out
    })

    output$risk_plot <- renderPlot({
      d <- risk_df()
      req(nrow(d) > 0)
      ggplot(d, aes(x = .data$risk_ratio, y = .data$neg_log10_p)) +
        geom_vline(xintercept = 1, linetype = "dashed") +
        geom_point(aes(size = .data$inc_act), alpha = 0.6,
                   colour = cfg$branding$primary_color) +
        geom_text(
          data = d[d$neg_log10_p > -log10(0.05), , drop = FALSE],
          aes(label = .data$pt), vjust = -0.8, size = 3
        ) +
        scale_x_log10() +
        labs(
          x = sprintf("Risk ratio (active vs %s)", risk_ref),
          y = "-log10(p)", size = "Active incidence"
        ) +
        theme_minimal()
    })

    # Drill-down: pick a subject with the most AEs to flow to Patient Profile.
    selected <- reactiveVal(NULL)

    output$subject_panel <- renderUI({
      df <- ae_filtered()
      req(nrow(df) > 0)
      counts <- sort(table(df[[subj_var]]), decreasing = TRUE)
      selectInput(
        session$ns("drill_subject"),
        "Inspect subject in Patient Profile",
        choices = c("(none)", names(counts)), selected = "(none)"
      )
    })

    observeEvent(input$drill_subject, {
      subj <- input$drill_subject
      if (is.null(subj) || identical(subj, "(none)")) {
        selected(NULL)
      } else {
        selected(subj)
        audit("ae_drilldown", list(subject = subj))
      }
    })

    output$dl_ae <- downloadHandler(
      filename = function() "adverse_events.docx",
      content = function(file) {
        audit("export", list(output = "adverse_events.docx"))
        tl_export_table(ae_tbl(), file, format = "docx",
                        title = "Adverse Events by SOC / Preferred Term")
      }
    )

    reactive(list(module = "adverse_events", selected_subject = selected()))
  })
}

`%||%` <- function(x, y) if (is.null(x)) y else x
