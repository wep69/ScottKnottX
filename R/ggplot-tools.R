# Publication-ready ggplot2 graphics -------------------------------------------

.sk_letters_from_legacy <- function(result) {
  if (ncol(result) <= 1L) return(rep("", nrow(result)))
  g <- result[, -1L, drop = FALSE]
  apply(g, 1L, function(z) paste(z[nzchar(trimws(as.character(z)))], collapse = ""))
}

.sk_select_analysis <- function(x, analysis) {
  if (!inherits(x, "SK.list")) return(x)
  if (identical(analysis, "all")) return(x$analyses)
  if (is.character(analysis)) {
    if (!analysis %in% names(x$analyses)) stop("Unknown analysis name.")
    return(x$analyses[[analysis]])
  }
  i <- as.integer(analysis)[1L]
  if (!is.finite(i) || i < 1L || i > length(x$analyses)) stop("Invalid analysis index.")
  x$analyses[[i]]
}


.sk_raw_plot_data <- function(model, vars, max.n = 500L) {
  if (is.null(model)) return(NULL)
  mf <- tryCatch(stats::model.frame(model), error = function(e) NULL)
  form <- tryCatch(stats::formula(model), error = function(e) NULL)
  if (is.null(mf) || is.null(form) || !is.symbol(form[[2L]])) return(NULL)
  response <- as.character(form[[2L]])
  vars <- unique(vars)
  if (!all(c(response, vars) %in% names(mf))) return(NULL)
  out <- mf[, unique(c(response, vars)), drop = FALSE]
  out$.response <- out[[response]]
  attr(out, "n") <- nrow(out)
  out
}

#' Publication theme for Scott-Knott figures
#' @param base_size Base font size.
#' @param base_family Base font family.
#' @param legend.position ggplot2 legend position.
#' @return A ggplot2 theme object.
#' @export
theme_sk_publication <- function(base_size = 11, base_family = "",
                                 legend.position = "top") {
  ggplot2::theme_bw(base_size = base_size, base_family = base_family) +
    ggplot2::theme(
      panel.grid.minor = ggplot2::element_blank(),
      panel.grid.major.x = ggplot2::element_blank(),
      panel.border = ggplot2::element_rect(linewidth = 0.6),
      axis.title = ggplot2::element_text(face = "bold"),
      axis.text = ggplot2::element_text(colour = "black"),
      strip.background = ggplot2::element_rect(fill = "grey95", colour = "black", linewidth = 0.5),
      strip.text = ggplot2::element_text(face = "bold"),
      legend.position = legend.position,
      legend.title = ggplot2::element_text(face = "bold"),
      plot.title = ggplot2::element_text(face = "bold", hjust = 0),
      plot.subtitle = ggplot2::element_text(hjust = 0),
      plot.caption = ggplot2::element_text(hjust = 0),
      plot.margin = ggplot2::margin(7, 9, 7, 7)
    )
}

#' Save a Scott-Knott ggplot for publication
#'
#' PDF and SVG are written as vector graphics. Raster formats default to 600 dpi.
#' @param plot A ggplot object returned by `SK_plot()`.
#' @param filename Output filename.
#' @param width,height Dimensions.
#' @param units Units used by ggplot2::ggsave.
#' @param dpi Raster resolution.
#' @param ... Additional arguments passed to ggplot2::ggsave.
#' @return The filename invisibly.
#' @export
SK_save_plot <- function(plot, filename, width = 7, height = 5,
                         units = "in", dpi = 600, ...) {
  if (!inherits(plot, "ggplot")) stop("'plot' must be a ggplot object.")
  ggplot2::ggsave(filename = filename, plot = plot, width = width, height = height,
                  units = units, dpi = dpi, ...)
  invisible(filename)
}
