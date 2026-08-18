# Publication graphics with alternative group displays -------------------------

.sk_plot_extract <- function(x) {
  if (inherits(x, "SK.generalized")) {
    dd <- x$table; est <- .sk_estimate_column(dd); ci <- .sk_ci_columns(dd)
    lower <- if (!is.null(ci$lower)) dd[[ci$lower]] else dd[[est]] - 1.96 * dd$SE
    upper <- if (!is.null(ci$upper)) dd[[ci$upper]] else dd[[est]] + 1.96 * dd$SE
    dd$.estimate <- dd[[est]]; dd$.lower <- lower; dd$.upper <- upper; dd$.letter <- dd$Group
    target <- if (is.null(x$target)) "parameter" else x$target
    raw.compatible <- identical(x$display.scale, "response") &&
      (!inherits(x$model, "gamlss") || target %in% c("mean", "median", "quantile")) &&
      (is.null(x$component) || identical(x$component, "response")) &&
      !(target %in% c("variance", "exceedance"))
    return(list(data = dd, which = .sk_label_vars(x$which), by = x$by,
                model = x$model, generalized = TRUE, raw.compatible = raw.compatible,
                target = target, estimand = x$estimand))
  }
  if (inherits(x, "SK.by")) {
    dd <- x$table; est <- .sk_estimate_column(dd); ci <- .sk_ci_columns(dd)
    lower <- if (!is.null(ci$lower)) dd[[ci$lower]] else dd[[est]] - 1.96 * dd$SE
    upper <- if (!is.null(ci$upper)) dd[[ci$upper]] else dd[[est]] + 1.96 * dd$SE
    dd$.estimate <- dd[[est]]; dd$.lower <- lower; dd$.upper <- upper; dd$.letter <- dd$Group
    z1 <- if (length(x$strata)) x$strata[[1L]] else NULL
    target <- if (is.null(z1$target)) "parameter" else z1$target
    raw.compatible <- !is.null(z1) && identical(z1$display.scale, "response") &&
      (!inherits(z1$model, "gamlss") || target %in% c("mean", "median", "quantile")) &&
      (is.null(z1$component) || identical(z1$component, "response")) &&
      !(target %in% c("variance", "exceedance"))
    return(list(data = dd, which = .sk_label_vars(x$which), by = x$by,
                model = if (!is.null(z1)) z1$model else NULL, generalized = TRUE,
                raw.compatible = raw.compatible, target = target,
                estimand = if (!is.null(z1)) z1$estimand else NULL))
  }
  if (inherits(x, "SK")) {
    dd <- x$info$Means; id <- setdiff(names(dd), "means")
    if (!length(id)) { dd$Level <- rownames(x$out$Result); id <- "Level" }
    dd$.estimate <- dd$means; dd$.lower <- x$info$ic$linf_se; dd$.upper <- x$info$ic$lsup_se
    dd$.letter <- .sk_letters_from_legacy(x$out$Result)
    return(list(data = dd, which = id, by = character(), model = NULL,
                generalized = FALSE, raw.compatible = TRUE, target = "mean", estimand = NULL))
  }
  stop("Use only with 'SK', 'SK.by', or 'SK.generalized' objects.")
}

.sk_bracket_data <- function(dd, x.var) {
  lev <- unique(as.character(dd[[x.var]]))
  pos <- setNames(seq_along(lev), lev)
  spl <- split(dd, dd$SK.numeric.group)
  do.call(rbind, lapply(spl, function(z) {
    zz <- pos[as.character(z[[x.var]])]
    data.frame(xmin = min(zz), xmax = max(zz),
               xmid = mean(range(zz)), group = as.character(z$Group[1L]),
               ymax = max(z$.upper, na.rm = TRUE), stringsAsFactors = FALSE)
  }))
}

SK_plot <- function(x, analysis = 1L,
                    type = c("auto", "means", "interaction"),
                    x.var = NULL, trace = NULL, facet = NULL,
                    show.data = c("auto", "yes", "no"),
                    raw.alpha = 0.22, raw.size = 1.15,
                    letters = TRUE,
                    group.display = c("letters", "bands", "brackets", "none"),
                    group.legend = FALSE,
                    interval = TRUE, connect = TRUE, dodge = 0.35,
                    letter.offset = 0.04, xlab = NULL, ylab = NULL,
                    title = NULL, subtitle = NULL, caption = NULL,
                    base_size = 11, base_family = "", legend.position = "top") {
  if (!requireNamespace("ggplot2", quietly = TRUE)) stop("Package 'ggplot2' is required for SK_plot().")
  type <- match.arg(type); show.data <- match.arg(show.data); group.display <- match.arg(group.display)
  if (!isTRUE(letters) && group.display == "letters") group.display <- "none"

  selected <- .sk_select_analysis(x, analysis)
  if (is.list(selected) && !inherits(selected, c("SK", "SK.by", "SK.generalized"))) {
    return(lapply(selected, SK_plot, type = type, x.var = x.var, trace = trace,
      facet = facet, show.data = show.data, raw.alpha = raw.alpha, raw.size = raw.size,
      letters = letters, group.display = group.display, group.legend = group.legend,
      interval = interval, connect = connect, dodge = dodge, letter.offset = letter.offset,
      xlab = xlab, ylab = ylab, title = title, subtitle = subtitle, caption = caption,
      base_size = base_size, base_family = base_family, legend.position = legend.position))
  }

  ex <- .sk_plot_extract(selected); dd <- ex$data
  wvars <- ex$which[ex$which %in% names(dd)]; bvars <- ex$by[ex$by %in% names(dd)]
  if (!length(wvars)) { dd$.Level <- seq_len(nrow(dd)); wvars <- ".Level" }
  if (type == "auto") type <- if (length(wvars) >= 2L) "interaction" else "means"
  if (is.null(x.var)) x.var <- wvars[1L]
  if (!x.var %in% names(dd)) stop("'x.var' was not found in the result table.")
  if (type == "interaction" && is.null(trace) && length(wvars) >= 2L) trace <- wvars[2L]
  if (!is.null(trace) && !trace %in% names(dd)) stop("'trace' was not found in the result table.")
  if (is.null(facet)) facet <- unique(c(setdiff(wvars, c(x.var, trace)), bvars))
  facet <- facet[facet %in% names(dd)]

  rng <- range(c(dd$.lower, dd$.upper), finite = TRUE); span <- diff(rng)
  if (!is.finite(span) || span <= 0) span <- max(abs(rng), 1)
  dd$.label_y <- dd$.upper + letter.offset * span
  dd$.band_y <- rng[1] - 0.06 * span

  raw <- if (isTRUE(ex$raw.compatible)) .sk_raw_plot_data(ex$model, unique(c(x.var, trace, facet))) else NULL
  if (show.data == "yes" && !isTRUE(ex$raw.compatible))
    warning("Observed responses are not overlaid because the plotted estimand is not on a directly comparable response scale.", call. = FALSE)
  add.raw <- !is.null(raw) && (show.data == "yes" || (show.data == "auto" && nrow(raw) <= 500L))

  bracket.mode <- group.display == "brackets" && (type == "means" || is.null(trace)) && !length(facet)
  if (group.display == "brackets" && !bracket.mode) {
    warning("group.display='brackets' is currently available for a single, unfaceted means panel; using letters for this plot.", call. = FALSE)
    group.display <- "letters"
  }

  if (bracket.mode) {
    ordlev <- as.character(dd[[x.var]][order(dd$.estimate, decreasing = TRUE)])
    dd[[x.var]] <- factor(dd[[x.var]], levels = unique(ordlev))
    if (!is.null(raw)) raw[[x.var]] <- factor(raw[[x.var]], levels = levels(dd[[x.var]]))
    dd$.xnum <- as.numeric(dd[[x.var]])
    br <- .sk_bracket_data(dd, x.var); br$y <- max(dd$.upper, na.rm = TRUE) + 0.07 * span
    br$ytick <- br$y - 0.025 * span
    p <- ggplot2::ggplot(dd, ggplot2::aes(x = .data$.xnum, y = .data$.estimate))
    if (add.raw) {
      raw$.xnum <- as.numeric(raw[[x.var]])
      p <- p + ggplot2::geom_jitter(data = raw,
        ggplot2::aes(x = .data$.xnum, y = .data$.response),
        inherit.aes = FALSE, width = 0.10, height = 0, alpha = raw.alpha, size = raw.size)
    }
    if (interval) p <- p + ggplot2::geom_errorbar(ggplot2::aes(ymin = .data$.lower, ymax = .data$.upper), width = 0.12, linewidth = 0.55)
    p <- p + ggplot2::geom_point(size = 2.5) +
      ggplot2::geom_segment(data = br, ggplot2::aes(x = .data$xmin, xend = .data$xmax,
                                                    y = .data$y, yend = .data$y), inherit.aes = FALSE) +
      ggplot2::geom_segment(data = br, ggplot2::aes(x = .data$xmin, xend = .data$xmin,
                                                    y = .data$ytick, yend = .data$y), inherit.aes = FALSE) +
      ggplot2::geom_segment(data = br, ggplot2::aes(x = .data$xmax, xend = .data$xmax,
                                                    y = .data$ytick, yend = .data$y), inherit.aes = FALSE) +
      ggplot2::geom_text(data = br, ggplot2::aes(x = .data$xmid, y = .data$y + 0.015 * span,
                                                label = .data$group), inherit.aes = FALSE,
                         fontface = "bold", vjust = 0) +
      ggplot2::scale_x_continuous(breaks = seq_along(levels(dd[[x.var]])), labels = levels(dd[[x.var]]))
  } else if (type == "means" || is.null(trace)) {
    p <- ggplot2::ggplot(dd, ggplot2::aes(x = .data[[x.var]], y = .data$.estimate))
    if (add.raw) p <- p + ggplot2::geom_jitter(data = raw,
      ggplot2::aes(x = .data[[x.var]], y = .data$.response), inherit.aes = FALSE,
      width = 0.10, height = 0, alpha = raw.alpha, size = raw.size)
    if (interval) p <- p + ggplot2::geom_errorbar(ggplot2::aes(ymin = .data$.lower, ymax = .data$.upper), width = 0.12, linewidth = 0.55)
    p <- p + ggplot2::geom_point(size = 2.5)
    if (group.display == "letters") p <- p + ggplot2::geom_text(
      ggplot2::aes(y = .data$.label_y, label = .data$.letter),
      vjust = 0, fontface = "bold", size = 3.7)
    if (group.display == "bands") p <- p + ggplot2::geom_tile(
      ggplot2::aes(y = .data$.band_y, fill = factor(.data$SK.numeric.group)),
      height = 0.035 * span, width = 0.82, alpha = 0.25, show.legend = group.legend)
  } else {
    pos <- ggplot2::position_dodge(width = dodge)
    p <- ggplot2::ggplot(dd, ggplot2::aes(x = .data[[x.var]], y = .data$.estimate,
      group = .data[[trace]], colour = .data[[trace]]))
    if (add.raw) p <- p + ggplot2::geom_point(data = raw,
      ggplot2::aes(x = .data[[x.var]], y = .data$.response,
                   colour = .data[[trace]], shape = .data[[trace]]), inherit.aes = FALSE,
      position = ggplot2::position_jitterdodge(jitter.width = 0.08, dodge.width = dodge),
      alpha = raw.alpha, size = raw.size, show.legend = FALSE)
    if (connect) p <- p + ggplot2::geom_line(ggplot2::aes(linetype = .data[[trace]]), linewidth = 0.6, position = pos)
    if (interval) p <- p + ggplot2::geom_errorbar(ggplot2::aes(ymin = .data$.lower, ymax = .data$.upper), width = 0.10, linewidth = 0.5, position = pos)
    p <- p + ggplot2::geom_point(ggplot2::aes(shape = .data[[trace]]), size = 2.5, position = pos)
    if (group.display == "letters") p <- p + ggplot2::geom_text(
      ggplot2::aes(y = .data$.label_y, label = .data$.letter), position = pos,
      vjust = 0, fontface = "bold", size = 3.5, show.legend = FALSE)
    if (group.display == "bands") p <- p + ggplot2::geom_point(
      ggplot2::aes(y = .data$.band_y, fill = factor(.data$SK.numeric.group)),
      shape = 22, size = 3.2, position = pos, alpha = 0.5, show.legend = group.legend)
  }

  if (length(facet)) p <- p + ggplot2::facet_wrap(stats::as.formula(paste("~", paste(facet, collapse = " + "))), scales = "free_x")
  if (is.null(xlab)) xlab <- x.var
  if (is.null(ylab)) {
    ylab <- if (!is.null(ex$target) && ex$target != "parameter") paste("Estimated", ex$target)
    else if (ex$generalized) "Estimated marginal mean" else "Mean"
  }
  if (is.null(caption) && ex$generalized && !is.null(ex$estimand)) {
    caption <- paste0("Scott-KnottX groups; averaging=", ex$estimand$averaging.scale,
                      ", inference=", ex$estimand$inference.scale,
                      ", display=", ex$estimand$display.scale, ".")
  }
  p <- p + ggplot2::labs(x = xlab, y = ylab, colour = trace, shape = trace, linetype = trace,
                          fill = "SK group", title = title, subtitle = subtitle, caption = caption) +
    theme_sk_publication(base_size = base_size, base_family = base_family,
                         legend.position = legend.position) +
    ggplot2::scale_y_continuous(expand = ggplot2::expansion(mult = c(if (group.display == "bands") 0.12 else 0.05,
                                                                      if (bracket.mode) 0.22 else 0.14)))
  p
}
