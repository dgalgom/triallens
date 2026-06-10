#' Export an rtables/tern table to .docx or .pdf
#'
#' Tabular clinical outputs export to Word (`.docx`, via officer/flextable) or
#' PDF (via the formatters PDF exporter). The Word path renders the table's
#' display matrix as a flextable so sponsors get an editable document.
#'
#' @param tbl An `rtables` TableTree (e.g. from tern).
#' @param file Output file path; extension determines format unless `format`
#'   is given.
#' @param format Output format, "docx" or "pdf". Defaults to the file
#'   extension.
#' @param title Optional title/caption for the document.
#'
#' @return The output file path, invisibly.
#' @importFrom formatters export_as_pdf
#' @importFrom tools file_ext
#' @export
tl_export_table <- function(tbl, file, format = tools::file_ext(file),
                            title = NULL) {
  format <- match.arg(tolower(format), c("docx", "pdf"))
  switch(format,
    docx = .tl_table_to_docx(tbl, file, title),
    pdf = formatters::export_as_pdf(tbl, file = file)
  )
  invisible(file)
}

#' @importFrom formatters matrix_form
#' @importFrom flextable flextable autofit set_caption theme_booktabs
#'   set_header_labels body_add_flextable
#' @importFrom officer read_docx body_add_par
.tl_table_to_docx <- function(tbl, file, title) {
  mf <- formatters::matrix_form(tbl)
  body <- mf[["strings"]]
  n_header <- mf[["nrow_header"]]
  if (is.null(n_header) || !is.finite(n_header) || n_header < 1L) {
    n_header <- 1L
  }
  # Positional, always-unique column keys avoid flextable failures when the
  # rendered header has empty or duplicated labels (common in tern tables).
  keys <- paste0("col", seq_len(ncol(body)))
  data_rows <- body[-seq_len(n_header), , drop = FALSE]
  df <- as.data.frame(data_rows, stringsAsFactors = FALSE)
  names(df) <- keys

  ft <- flextable::flextable(df, col_keys = keys)
  header_labels <- as.list(body[n_header, ])
  names(header_labels) <- keys
  ft <- do.call(flextable::set_header_labels, c(list(ft), header_labels))
  ft <- flextable::theme_booktabs(flextable::autofit(ft))
  if (!is.null(title)) {
    ft <- flextable::set_caption(ft, title)
  }
  doc <- officer::read_docx()
  if (!is.null(title)) {
    doc <- officer::body_add_par(doc, title, style = "heading 1")
  }
  doc <- flextable::body_add_flextable(doc, ft)
  print(doc, target = file)
  invisible(file)
}

#' Export a ggplot to PNG or SVG
#'
#' @param plot A ggplot object.
#' @param file Output file path; extension determines format unless `format`
#'   is given.
#' @param format "png" or "svg". Defaults to the file extension.
#' @param width,height Dimensions in inches.
#' @param dpi Resolution for raster output.
#'
#' @return The output file path, invisibly.
#' @importFrom ggplot2 ggsave
#' @export
tl_export_plot <- function(plot, file, format = tools::file_ext(file),
                           width = 10, height = 6, dpi = 300) {
  format <- match.arg(tolower(format), c("png", "svg"))
  ggplot2::ggsave(
    filename = file, plot = plot, device = format,
    width = width, height = height, dpi = dpi
  )
  invisible(file)
}
