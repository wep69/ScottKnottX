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
  if (is.null(mf)) return(NULL)
  resp <- tryCatch(stats::model.response(mf), error = function(e) NULL)
  if (is.null(resp)) return(NULL)
  ## Success/failure counts, e.g. cbind(y, n - y) in a binomial glm: the
  ## plotted estimate is a proportion, so the comparable observed value
  ## is the per-row success proportion, not the raw counts.
  if (is.matrix(resp)) {
    if (ncol(resp) != 2L) return(NULL)
    tot <- resp[, 1L] + resp[, 2L]
    response <- ifelse(tot > 0, resp[, 1L] / tot, NA_real_)
  } else if (is.numeric(resp)) {
    response <- resp
  } else {
    ## A categorical response (e.g. an ordinal outcome) has no numeric
    ## observed value comparable with the plotted estimand.
    return(NULL)
  }
  vars <- unique(vars)
  if (!all(vars %in% names(mf))) return(NULL)
  out <- mf[, unique(vars), drop = FALSE]
  out$.response <- as.numeric(response)
  attr(out, "n") <- nrow(out)
  out
}

## Okabe-Ito colourblind-safe palette (Okabe & Ito, 2008, "Color Universal
## Design"). Order puts the most distinguishable hues first; black is kept
## last so traces and group bands stay colourful by default. The same
## sequence drives trace colours and group-band fills, so a group keeps
## its colour across panels and displays.
.sk_okabe_ito <- c(
  blue = "#0072B2", orange = "#E69F00", bluish_green = "#009E73",
  vermillion = "#D55E00", reddish_purple = "#CC79A7", sky_blue = "#56B4E9",
  yellow = "#F0E442", black = "#000000"
)

## Colour sequence for n trace levels (or n groups). More than eight levels
## exceed the Okabe-Ito set: extra levels fall back to evenly spaced hues
## and the user is warned, instead of silently reusing a colour.
.sk_sk_palette <- function(n) {
  n <- as.integer(n)
  if (!is.finite(n) || n < 1L) return(character())
  base <- unname(.sk_okabe_ito)
  if (n <= length(base)) return(base[seq_len(n)])
  warning("More than ", length(base), " levels exceed the colourblind-safe ",
          "Okabe-Ito palette; extra levels use evenly spaced hues.",
          call. = FALSE)
  c(base, grDevices::hcl(h = seq(15, 375, length.out = n - length(base) + 1L)[-1L],
                          c = 100, l = 65)[seq_len(n - length(base))])
}

## Map each numeric Scott-Knott group to its letter, for band fills and
## legends. Letters are taken from the plotted table itself, so per-stratum
## partitions (SK.by) label bands with the letters of that stratum.
.sk_group_labels <- function(dd) {
  if (!all(c("SK.numeric.group", "Group") %in% names(dd))) return(NULL)
  key <- unique(dd[, c("SK.numeric.group", "Group")])
  key <- key[order(key$SK.numeric.group), , drop = FALSE]
  ## A numeric code must map to exactly one letter; if a stratum ever
  ## disagrees, keep the numeric code instead of inventing a label.
  dup <- duplicated(key$SK.numeric.group) | duplicated(key$SK.numeric.group, fromLast = TRUE)
  if (any(dup)) return(NULL)
  stats::setNames(as.character(key$Group), as.character(key$SK.numeric.group))
}

#' Publication theme for Scott-Knott figures
#'
#' A \code{theme_bw()} base with grid lines kept only on the y axis, bold
#' axis titles and strip text, and a slightly enlarged plot margin so
#' letters and brackets are not clipped at export. Font sizes are in
#' points at \code{base_size} (default 11 pt, the size used for the
#' 7 x 5 in default figure); line widths are fixed in the theme so the
#' figure looks the same at 300 dpi, 600 dpi and in vector PDF/SVG
#' output. Colours for traces and group bands come from the
#' colourblind-safe Okabe-Ito palette, see \code{\link{SK_plot}}.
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
      axis.ticks = ggplot2::element_line(linewidth = 0.5),
      strip.background = ggplot2::element_rect(fill = "grey95", colour = "black", linewidth = 0.5),
      strip.text = ggplot2::element_text(face = "bold"),
      legend.position = legend.position,
      legend.title = ggplot2::element_text(face = "bold"),
      legend.key.size = ggplot2::unit(0.9, "lines"),
      plot.title = ggplot2::element_text(face = "bold", hjust = 0),
      plot.subtitle = ggplot2::element_text(hjust = 0),
      plot.caption = ggplot2::element_text(hjust = 0),
      plot.margin = ggplot2::margin(7, 9, 7, 7)
    )
}

## Alt text for SK_plot() figures -------------------------------------------
##
## The alt text is generated from the plotted means table itself (the same
## data the figure draws), so it always agrees with the figure: number of
## plotted levels, number of Scott-Knott groups, and, for each level, the
## estimate, the 95% interval and the group letter. Strata (trace levels and
## facet panels) are spelled out, because the same letter means different
## things in different strata. Very wide tables (> 30 rows) are summarised
## per group instead of per level, so the text stays readable by a screen
## reader. The text is stored both in the ggplot labels (ggplot2 >= 3.5
## `labs(alt = ...)`, which survives `+`) and as the `sk_alt_text`
## attribute, and `SK_plot_alt_text()` retrieves it.
.sk_alt_num <- function(x) {
  if (length(x) != 1L || !is.finite(x)) return("NA")
  format(signif(x, 3), trim = TRUE, scientific = FALSE)
}

.sk_plot_alt_text <- function(dd, x.var, trace, facet, ylab, group.display) {
  if (is.null(dd) || !nrow(dd) || !all(c(".estimate", ".lower", ".upper", ".letter") %in% names(dd)))
    return("")
  n.lev <- nrow(dd)
  letters <- dd$.letter
  letters <- letters[!is.na(letters) & nzchar(as.character(letters))]
  n.groups <- length(unique(letters))
  intro <- paste0("Scott-KnottX figure: ", ylab, " by ", x.var)
  if (!is.null(trace)) intro <- paste0(intro, ", with ", trace, " traces")
  if (length(facet)) intro <- paste0(intro, ", faceted by ", paste(facet, collapse = " and "))
  intro <- paste0(intro, ". ", n.lev, if (n.lev == 1L) " plotted level" else " plotted levels",
                  " in ", n.groups, if (n.groups == 1L) " Scott-Knott group" else " Scott-Knott groups", ".")
  display <- switch(group.display,
    letters = "Groups are shown as letters above the intervals.",
    bands = "Groups are shown as coloured strips below the data.",
    brackets = "Groups are shown as brackets above the intervals.",
    none = "No group annotation is drawn on the figure.",
    "Groups are shown as letters above the intervals.")
  strata.vars <- c(trace, facet)
  strata.vars <- strata.vars[!is.null(strata.vars) & strata.vars %in% names(dd)]
  fmt_entry <- function(i) {
    paste0(as.character(dd[[x.var]][i]), ": ", .sk_alt_num(dd$.estimate[i]),
           " (95% CI ", .sk_alt_num(dd$.lower[i]), " to ", .sk_alt_num(dd$.upper[i]),
           "), group ", dd$.letter[i])
  }
  if (n.lev <= 30L) {
    if (length(strata.vars)) {
      key <- interaction(dd[, strata.vars, drop = FALSE], drop = TRUE, lex.order = TRUE)
      body <- vapply(split(seq_len(n.lev), key), function(ii) {
        ## Extract one variable at a time: as.character() on a data
        ## frame row returns factor codes, not the level labels.
        lab <- paste(vapply(strata.vars, function(v)
          paste0(v, " = ", as.character(dd[[v]][ii[1L]])), character(1)),
          collapse = ", ")
        paste0("Within ", lab, ": ", paste(vapply(ii, fmt_entry, character(1)), collapse = "; "), ".")
      }, character(1))
      body <- paste(body, collapse = " ")
    } else {
      body <- paste(vapply(seq_len(n.lev), fmt_entry, character(1)), collapse = "; ")
      body <- paste0(body, ".")
    }
  } else {
    ## Wide table: one line per group (levels and estimate range).
    grp <- split(seq_len(n.lev), dd$.letter)
    body <- vapply(names(grp), function(g) {
      ii <- grp[[g]]
      rng <- range(dd$.estimate[ii], finite = TRUE)
      paste0("Group ", g, ": ", paste(as.character(dd[[x.var]][ii]), collapse = ", "),
             " (estimates ", .sk_alt_num(rng[1]), " to ", .sk_alt_num(rng[2]), ").")
    }, character(1))
    body <- paste(body, collapse = " ")
  }
  paste(intro, display, body,
        "Levels sharing a letter belong to the same Scott-Knott group.")
}

#' Retrieve the alt text of a Scott-Knott plot
#'
#' Returns the alternative text generated by \code{\link{SK_plot}} from the
#' plotted means table (levels, estimates, 95% intervals and Scott-Knott
#' group letters, spelled out per trace level and facet panel). The text is
#' stored in the ggplot labels (\code{labs(alt = ...)}) and as the
#' \code{sk_alt_text} attribute, so it survives adding layers or themes
#' with \code{+}. \code{SK_save_plot()} writes it to a sidecar
#' \code{.alt.txt} file next to the figure.
#' @param plot A ggplot object returned by \code{SK_plot()}, or a list of
#'   them (as returned for \code{analysis = "all"}).
#' @return A single character string, a list of strings for a list of
#'   plots, or \code{NULL} when the plot carries no alt text (e.g. a plot
#'   not made by \code{SK_plot()}).
#' @export
SK_plot_alt_text <- function(plot) {
  if (inherits(plot, "ggplot")) {
    alt <- plot$labels$alt
    if (is.null(alt) || !length(alt) || !nzchar(alt)) alt <- attr(plot, "sk_alt_text")
    if (is.null(alt) || !length(alt) || !nzchar(alt)) return(NULL)
    return(alt)
  }
  if (is.list(plot)) return(lapply(plot, SK_plot_alt_text))
  stop("'plot' must be a ggplot object returned by SK_plot().")
}

#' Save a Scott-Knott ggplot for publication
#'
#' PDF and SVG are written as vector graphics (the \code{dpi} argument is
#' ignored for them). Raster formats (PNG, TIFF, JPEG) default to 600 dpi;
#' the requested resolution is written into the file metadata (PNG
#' \code{pHYs} chunk, TIFF resolution tags), so a 7 x 5 in figure at
#' 600 dpi is stored as 4200 x 3000 px. JPEG files written by the R jpeg
#' device carry no dpi metadata (only the pixel dimensions are exact), so
#' prefer PNG or TIFF when the journal checks dpi from the file. The
#' default PDF device uses the standard PDF base-14 fonts (Helvetica),
#' which are not embedded; for fully embedded fonts pass
#' \code{device = grDevices::cairo_pdf}. TIFF files can be compressed
#' with \code{compression = "lzw"}. Recommended sizes follow the usual
#' journal columns: 3.5 in (89 mm, single column) or 7 in (178 mm,
#' double column) wide; see the v02-interactions-publication-plots vignette for a checklist.
#'
#' When the plot was made by \code{SK_plot()} it carries alt text (see
#' \code{\link{SK_plot_alt_text}}); with \code{alt.text = TRUE} (the
#' default) that text is written to a sidecar file next to the figure with
#' the same base name and the suffix \code{.alt.txt} (e.g.
#' \code{figure.png} -> \code{figure.alt.txt}), for submission alongside
#' the figure or for screen-reader use. Vector formats do not embed alt
#' text in the file itself; the sidecar is the accessible copy.
#' @param plot A ggplot object returned by `SK_plot()`.
#' @param filename Output filename.
#' @param width,height Dimensions.
#' @param units Units used by ggplot2::ggsave.
#' @param dpi Raster resolution.
#' @param alt.text Write the plot alt text to a sidecar `.alt.txt` file
#'   when the plot carries one.
#' @param ... Additional arguments passed to ggplot2::ggsave.
#' @return The filename invisibly.
#' @export
SK_save_plot <- function(plot, filename, width = 7, height = 5,
                         units = "in", dpi = 600, alt.text = TRUE, ...) {
  if (!inherits(plot, "ggplot")) stop("'plot' must be a ggplot object.")
  ggplot2::ggsave(filename = filename, plot = plot, width = width, height = height,
                  units = units, dpi = dpi, ...)
  if (isTRUE(alt.text)) {
    alt <- SK_plot_alt_text(plot)
    if (is.character(alt) && length(alt) == 1L && nzchar(alt)) {
      alt.file <- paste0(tools::file_path_sans_ext(filename), ".alt.txt")
      writeLines(alt, con = alt.file)
    }
  }
  invisible(filename)
}
