# Publication graphics with alternative group displays -------------------------

## Targets whose plotted value is not an observed response, so the raw
## data overlay is suppressed for them. Response-scale targets
## ("parameter", "mean", "median", "quantile") stay compatible, except
## that a gamlss "parameter" target is a distributional parameter.
.sk_nonresponse_targets <- c(
  variance = "distributional variance",
  exceedance = "probability of exceeding a threshold",
  exceedance_probability = "probability of exceeding a threshold",
  precision = "precision parameter",
  probability = "category probability",
  cumulative_probability = "cumulative category probability",
  latent = "latent-scale value",
  linear_predictor = "linear predictor",
  mean_class = "model-based expected class"
)

.sk_raw_reason_generalized <- function(x, target, component) {
  if (!is.null(component) && !identical(component, "response"))
    return(paste0("component '", component, "' is not the observed response"))
  if (target %in% names(.sk_nonresponse_targets))
    return(paste0("target '", target, "' is not an observed response (it is a ",
                  .sk_nonresponse_targets[[target]], ")"))
  if (inherits(x$model, "gamlss") && !target %in% c("mean", "median", "quantile"))
    return(paste0("target '", target,
                  "' for a gamlss fit is a distributional parameter, not the observed response"))
  if (is.null(x$display.scale) || !identical(x$display.scale, "response"))
    return(paste0("display.scale is '",
                  if (is.null(x$display.scale)) "link" else x$display.scale,
                  "', so the plotted estimates are on the link scale while the observed responses are on the response scale"))
  NULL
}

.sk_plot_extract <- function(x) {
  if (inherits(x, "SK.generalized")) {
    dd <- x$table; est <- .sk_estimate_column(dd); ci <- .sk_ci_columns(dd)
    lower <- if (!is.null(ci$lower)) dd[[ci$lower]] else dd[[est]] - 1.96 * dd$SE
    upper <- if (!is.null(ci$upper)) dd[[ci$upper]] else dd[[est]] + 1.96 * dd$SE
    dd$.estimate <- dd[[est]]; dd$.lower <- lower; dd$.upper <- upper; dd$.letter <- dd$Group
    target <- if (is.null(x$target)) "parameter" else x$target
    display.scale <- if (is.null(x$display.scale)) "response" else x$display.scale
    raw.reason <- .sk_raw_reason_generalized(x, target, x$component)
    return(list(data = dd, which = .sk_label_vars(x$which), by = x$by,
                model = x$model, generalized = TRUE,
                raw.compatible = is.null(raw.reason), raw.reason = raw.reason,
                target = target, display.scale = display.scale,
                estimand = x$estimand))
  }
  if (inherits(x, "SK.by")) {
    dd <- x$table; est <- .sk_estimate_column(dd); ci <- .sk_ci_columns(dd)
    lower <- if (!is.null(ci$lower)) dd[[ci$lower]] else dd[[est]] - 1.96 * dd$SE
    upper <- if (!is.null(ci$upper)) dd[[ci$upper]] else dd[[est]] + 1.96 * dd$SE
    dd$.estimate <- dd[[est]]; dd$.lower <- lower; dd$.upper <- upper; dd$.letter <- dd$Group
    z1 <- if (length(x$strata)) x$strata[[1L]] else NULL
    target <- if (is.null(z1$target)) "parameter" else z1$target
    display.scale <- if (is.null(z1$display.scale)) "response" else z1$display.scale
    raw.reason <- if (is.null(z1)) "no stratum is available" else
      .sk_raw_reason_generalized(z1, target, z1$component)
    return(list(data = dd, which = .sk_label_vars(x$which), by = x$by,
                model = if (!is.null(z1)) z1$model else NULL, generalized = TRUE,
                raw.compatible = is.null(raw.reason), raw.reason = raw.reason,
                target = target, display.scale = display.scale,
                estimand = if (!is.null(z1)) z1$estimand else NULL))
  }
  if (inherits(x, "SK")) {
    dd <- x$info$Means; id <- setdiff(names(dd), "means")
    if (!length(id)) { dd$Level <- rownames(x$out$Result); id <- "Level" }
    dd$.estimate <- dd$means; dd$.lower <- x$info$ic$linf_se; dd$.upper <- x$info$ic$lsup_se
    dd$.letter <- .sk_letters_from_legacy(x$out$Result)
    ## Legacy objects have no Group/numeric-group columns, which the
    ## bands and brackets displays need; derive them from the letters.
    dd$Group <- dd$.letter
    dd$SK.numeric.group <- match(dd$.letter, sort(unique(dd$.letter)))
    return(list(data = dd, which = id, by = character(), model = NULL,
                generalized = FALSE, raw.compatible = FALSE,
                raw.reason = paste0("the legacy 'SK' object does not store the fitted model, ",
                                    "so the original observations cannot be recovered ",
                                    "(re-run SK() on the model object for the raw overlay)"),
                target = "mean", display.scale = "response", estimand = NULL))
  }
  stop("Use only with 'SK', 'SK.by', or 'SK.generalized' objects.")
}

## Bracket geometry for one display stratum (one facet panel, or one
## trace level within a panel). Cells sharing a letter form one bracket
## per contiguous run in display order, so a group that is not
## contiguous in that order is drawn as one bracket per run instead of
## a bracket spanning unrelated cells. A single-cell group gets a
## minimum-width bracket (min.half.width on each side) instead of a
## bare tick. `y` is the stratum's own bracket height, from its largest
## interval upper bound.
.sk_bracket_data <- function(dd, x.var, strata.vars = character(),
                             min.half.width = 0.35) {
  if (!all(c(".xnum", ".upper", ".letter") %in% names(dd))) return(NULL)
  strata.vars <- strata.vars[strata.vars %in% names(dd)]
  key <- if (length(strata.vars))
    interaction(dd[, strata.vars, drop = FALSE], drop = TRUE, lex.order = TRUE)
  else factor(rep(1L, nrow(dd)))
  out <- lapply(split(seq_len(nrow(dd)), key), function(ii) {
    z <- dd[ii, , drop = FALSE]
    ymax <- suppressWarnings(max(z$.upper, na.rm = TRUE))
    if (!is.finite(ymax)) return(NULL)
    zz <- z[order(z$.xnum), , drop = FALSE]
    run.id <- cumsum(c(TRUE, zz$.letter[-1L] != zz$.letter[-nrow(zz)]))
    do.call(rbind, lapply(split(seq_len(nrow(zz)), run.id), function(jj) {
      w <- zz[jj, , drop = FALSE]
      xmin <- min(w$.xnum); xmax <- max(w$.xnum)
      if (xmax - xmin < 2 * min.half.width) {
        mid <- mean(c(xmin, xmax))
        xmin <- mid - min.half.width; xmax <- mid + min.half.width
      }
      cbind(w[1L, strata.vars, drop = FALSE],
            data.frame(xmin = xmin, xmax = xmax, xmid = mean(c(xmin, xmax)),
                       group = as.character(w$.letter[1L]), ymax = ymax,
                       stringsAsFactors = FALSE))
    }))
  })
  out <- do.call(rbind, out)
  if (is.null(out)) return(NULL)
  rownames(out) <- NULL
  out
}

## Dodge offsets used by ggplot2::position_dodge(width): n levels share
## `width`, each centred at (i - (n + 1) / 2) * width / n. SK_plot
## reproduces them so brackets and bands sit exactly on the dodged
## points instead of guessing the positions.
.sk_dodge_offsets <- function(n, width) {
  if (n <= 1L) return(0)
  (seq_len(n) - (n + 1L) / 2) * width / n
}

#' Editable publication-ready Scott-KnottX graphics
#'
#' Creates editable \code{ggplot2} figures for Scott-KnottX results, with
#' estimates, confidence intervals, interaction traces, facets, and
#' alternative group displays. Trace colours and group-band fills use the
#' colourblind-safe Okabe-Ito palette
#' (\code{#0072B2}, \code{#E69F00}, \code{#009E73}, \code{#D55E00},
#' \code{#CC79A7}, \code{#56B4E9}, \code{#F0E442}, \code{#000000};
#' Okabe & Ito, 2008), in that order; more than eight trace levels or
#' groups fall back to evenly spaced hues with a warning.
#'
#' @param x An \code{SK}, \code{SK.generalized}, \code{SK.by}, or
#'   \code{SK.list} object.
#' @param analysis Analysis name/index for \code{SK.list}, or \code{"all"}.
#' @param type Means or interaction display.
#' @param x.var,trace,facet Variables used for the x axis, interaction
#'   traces, and facets.
#' @param show.data Whether compatible observed responses are overlaid:
#'   \code{"auto"} overlays them when at most 500 observations are
#'   available, \code{"yes"} always tries, \code{"no"} never does.
#'   Observed responses are shown only when the plotted estimand is on
#'   the response scale and is itself an observed response: they are
#'   suppressed for link-scale displays, for distributional targets
#'   (variance, exceedance and exceedance probability, precision,
#'   probability and cumulative probability, latent scale, linear
#'   predictor, expected class), for non-response model components
#'   (e.g. zero-inflation or dispersion), and for legacy \code{SK}
#'   objects, which do not store the fitted model. With
#'   \code{show.data = "yes"} the warning names the exact reason.
#'   Binomial \code{cbind(success, failure)} responses are overlaid as
#'   per-row success proportions.
#' @param raw.alpha,raw.size Appearance of observed responses.
#' @param letters Backward-compatible logical controlling letter display.
#' @param group.display Display groups as letters, a group strip/band,
#'   brackets, or no annotation. \code{"brackets"} draws one bracket per
#'   contiguous run of a group: a single unfaceted means panel is
#'   reordered by the estimate, an interaction plot gets one bracket set
#'   per trace level (at the dodged positions), and a faceted plot gets
#'   one bracket set per panel, each at that panel's own height. A
#'   single-cell group gets a minimum-width bracket instead of a bare
#'   tick. \code{"bands"} draws a strip below the data (never on top of
#'   the observed responses) coloured by group; with
#'   \code{group.legend = TRUE} the legend labels the strips with the
#'   group letters.
#' @param group.legend Show the fill legend used by bands.
#' @param interval Show confidence intervals.
#' @param connect Connect interaction means.
#' @param dodge Horizontal dodge width.
#' @param letter.offset Vertical spacing above intervals.
#' @param xlab,ylab,title,subtitle,caption Figure labels. The default
#'   y label names the plotted scale: on the link scale it reads
#'   \code{"Estimated ... (link scale)"}.
#' @param base_size,base_family,legend.position Theme controls.
#' @return A \code{ggplot} object (or a list of them for
#'   \code{analysis = "all"}). The plot carries alt text generated from
#'   the plotted means table (levels, estimates, 95% intervals and
#'   Scott-Knott group letters, per trace level and facet panel), stored
#'   in the ggplot labels (\code{labs(alt = ...)}) and as the
#'   \code{sk_alt_text} attribute; retrieve it with
#'   \code{SK_plot_alt_text()}. The same numbers are available as a data
#'   frame from \code{SK_table(x)} (for \code{SK.list}, one table per
#'   analysis), which is the reproducible text version of the figure.
#'   Legacy \code{SK} tables give means and letters but no intervals.
#' @examples
#' set.seed(5)
#' d <- expand.grid(trt = factor(LETTERS[1:5]), rep = 1:12)
#' d$y <- rpois(nrow(d), c(3, 3.2, 6, 9, 9.2)[d$trt])
#' m <- glm(y ~ trt, poisson(), data = d)
#' sk <- SK(m, which = "trt", B = 199, seed = 1)
#'
#' ## Example 1: editable letters
#' p1 <- SK_plot(sk, group.display = "letters")
#' p1 + ggplot2::labs(title = "Editable Scott-KnottX figure")
#'
#' ## Example 2: lower-ink group bands
#' SK_plot(sk, group.display = "bands", group.legend = TRUE)
#'
#' ## Example 3: exclusive-group brackets
#' SK_plot(sk, group.display = "brackets", show.data = "no")
#' @export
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

  raw <- if (isTRUE(ex$raw.compatible)) .sk_raw_plot_data(ex$model, unique(c(x.var, trace, facet))) else NULL
  if (show.data == "yes" && !isTRUE(ex$raw.compatible))
    warning("Observed responses are not overlaid: ", ex$raw.reason, ".", call. = FALSE)
  if (show.data == "yes" && isTRUE(ex$raw.compatible) && is.null(raw))
    warning("Observed responses are not overlaid: they could not be recovered from the fitted model.", call. = FALSE)
  add.raw <- !is.null(raw) && (show.data == "yes" || (show.data == "auto" && nrow(raw) <= 500L))

  ## Bands sit below everything plotted (intervals and observed data),
  ## never on top of the raw points.
  floor_y <- suppressWarnings(min(c(dd$.lower, if (!is.null(raw)) raw$.response), na.rm = TRUE))
  if (!is.finite(floor_y)) floor_y <- rng[1]
  dd$.band_y <- floor_y - 0.06 * span

  ## Band fill factor, labelled with the group letters for the legend.
  grp.lab <- .sk_group_labels(dd)
  dd$.group_lab <- if (!is.null(grp.lab))
    factor(dd$SK.numeric.group, levels = names(grp.lab), labels = grp.lab)
  else factor(dd$SK.numeric.group)
  n.groups <- nlevels(dd$.group_lab)
  trace.lev <- if (!is.null(trace)) levels(factor(dd[[trace]])) else character()
  n.trace <- length(trace.lev)

  ## --- brackets: numeric x positions, one set per stratum -------------
  use.brackets <- group.display == "brackets"
  br <- NULL
  if (use.brackets) {
    if (!is.null(trace)) {
      off <- stats::setNames(.sk_dodge_offsets(n.trace, dodge), trace.lev)
      dd$.xnum <- as.numeric(factor(dd[[x.var]])) + unname(off[as.character(dd[[trace]])])
      if (!is.null(raw)) {
        raw$.xnum <- as.numeric(factor(raw[[x.var]], levels = levels(factor(dd[[x.var]])))) +
          unname(off[as.character(raw[[trace]])]) +
          stats::runif(nrow(raw), -0.04, 0.04)
      }
      br <- .sk_bracket_data(dd, x.var, strata.vars = c(trace, facet),
                             min.half.width = dodge * 0.4)
    } else {
      ordlev <- as.character(dd[[x.var]][order(dd$.estimate, decreasing = TRUE)])
      dd[[x.var]] <- factor(dd[[x.var]], levels = unique(ordlev))
      if (!is.null(raw)) raw[[x.var]] <- factor(raw[[x.var]], levels = levels(dd[[x.var]]))
      dd$.xnum <- as.numeric(dd[[x.var]])
      if (!is.null(raw)) raw$.xnum <- as.numeric(raw[[x.var]])
      br <- .sk_bracket_data(dd, x.var, strata.vars = facet, min.half.width = 0.35)
    }
    if (is.null(br) || !nrow(br)) {
      warning("group.display='brackets' could not be computed (no finite interval upper bounds); using letters for this plot.", call. = FALSE)
      group.display <- "letters"; use.brackets <- FALSE; br <- NULL
    } else {
      br$y <- br$ymax + 0.07 * span
      br$ytick <- br$y - 0.025 * span
    }
  }

  ## Numeric x for interaction bands (same dodge offsets as the points).
  use.numeric.trace <- !is.null(trace) && group.display == "bands"
  if (use.numeric.trace && is.null(dd$.xnum)) {
    off <- stats::setNames(.sk_dodge_offsets(n.trace, dodge), trace.lev)
    dd$.xnum <- as.numeric(factor(dd[[x.var]])) + unname(off[as.character(dd[[trace]])])
  }

  if (use.brackets) {
    if (is.null(trace)) {
      p <- ggplot2::ggplot(dd, ggplot2::aes(x = .data$.xnum, y = .data$.estimate))
      if (add.raw) {
        p <- p + ggplot2::geom_jitter(data = raw,
          ggplot2::aes(x = .data$.xnum, y = .data$.response),
          inherit.aes = FALSE, width = 0.10, height = 0, alpha = raw.alpha, size = raw.size)
      }
      if (interval) p <- p + ggplot2::geom_errorbar(ggplot2::aes(ymin = .data$.lower, ymax = .data$.upper), width = 0.12, linewidth = 0.55)
      p <- p + ggplot2::geom_point(size = 2.5)
    } else {
      p <- ggplot2::ggplot(dd, ggplot2::aes(x = .data$.xnum, y = .data$.estimate,
        colour = .data[[trace]], group = .data[[trace]]))
      if (add.raw) {
        p <- p + ggplot2::geom_point(data = raw,
          ggplot2::aes(x = .data$.xnum, y = .data$.response,
                       colour = .data[[trace]], shape = .data[[trace]]), inherit.aes = FALSE,
          alpha = raw.alpha, size = raw.size, show.legend = FALSE)
      }
      if (connect) p <- p + ggplot2::geom_line(ggplot2::aes(linetype = .data[[trace]]), linewidth = 0.6)
      if (interval) p <- p + ggplot2::geom_errorbar(ggplot2::aes(ymin = .data$.lower, ymax = .data$.upper), width = 0.10, linewidth = 0.5)
      p <- p + ggplot2::geom_point(ggplot2::aes(shape = .data[[trace]]), size = 2.5)
    }
    p <- p +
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
      ggplot2::aes(y = .data$.band_y, fill = .data$.group_lab),
      height = 0.035 * span, width = 0.82, alpha = 0.25, show.legend = group.legend)
  } else if (use.numeric.trace) {
    p <- ggplot2::ggplot(dd, ggplot2::aes(x = .data$.xnum, y = .data$.estimate,
      group = .data[[trace]], colour = .data[[trace]]))
    if (add.raw) {
      raw$.xnum <- as.numeric(factor(raw[[x.var]], levels = levels(factor(dd[[x.var]])))) +
        unname(stats::setNames(.sk_dodge_offsets(n.trace, dodge), trace.lev)[as.character(raw[[trace]])]) +
        stats::runif(nrow(raw), -0.04, 0.04)
      p <- p + ggplot2::geom_point(data = raw,
        ggplot2::aes(x = .data$.xnum, y = .data$.response,
                     colour = .data[[trace]], shape = .data[[trace]]), inherit.aes = FALSE,
        alpha = raw.alpha, size = raw.size, show.legend = FALSE)
    }
    if (connect) p <- p + ggplot2::geom_line(ggplot2::aes(linetype = .data[[trace]]), linewidth = 0.6)
    if (interval) p <- p + ggplot2::geom_errorbar(ggplot2::aes(ymin = .data$.lower, ymax = .data$.upper), width = 0.10, linewidth = 0.5)
    p <- p + ggplot2::geom_point(ggplot2::aes(shape = .data[[trace]]), size = 2.5) +
      ggplot2::geom_tile(ggplot2::aes(x = .data$.xnum, y = .data$.band_y, fill = .data$.group_lab),
                         width = dodge / n.trace * 0.85, height = 0.035 * span, alpha = 0.25,
                         show.legend = group.legend) +
      ggplot2::scale_x_continuous(breaks = seq_along(levels(factor(dd[[x.var]]))),
                                  labels = levels(factor(dd[[x.var]])))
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
  }

  ## Colourblind-safe trace colours and group-band fills.
  if (!is.null(trace)) p <- p + ggplot2::scale_colour_manual(values = .sk_sk_palette(n.trace))
  if (group.display == "bands") {
    p <- p + ggplot2::scale_fill_manual(values = .sk_sk_palette(n.groups))
  }

  if (length(facet)) p <- p + ggplot2::facet_wrap(stats::as.formula(paste("~", paste(facet, collapse = " + "))), scales = "free_x")
  if (is.null(xlab)) xlab <- x.var
  if (is.null(ylab)) {
    ylab <- if (!is.null(ex$target) && ex$target != "parameter") paste("Estimated", ex$target)
    else if (ex$generalized) "Estimated marginal mean" else "Mean"
    if (isTRUE(ex$generalized) && !is.null(ex$display.scale) && ex$display.scale != "response")
      ylab <- paste0(ylab, " (link scale)")
  }
  if (is.null(caption) && ex$generalized && !is.null(ex$estimand)) {
    caption <- paste0("Scott-KnottX groups; averaging=", ex$estimand$averaging.scale,
                      ", inference=", ex$estimand$inference.scale,
                      ", display=", ex$estimand$display.scale, ".")
  }
  lab.args <- list(x = xlab, y = ylab, title = title, subtitle = subtitle, caption = caption)
  if (!is.null(trace)) lab.args <- c(lab.args, list(colour = trace, shape = trace, linetype = trace))
  if (group.display == "bands") lab.args <- c(lab.args, list(fill = "SK group"))
  ## Alt text from the plotted table (levels, estimates, intervals,
  ## letters, per stratum); stored in the labels and as an attribute so
  ## SK_save_plot() can write the .alt.txt sidecar.
  alt.text <- .sk_plot_alt_text(dd, x.var = x.var, trace = trace, facet = facet,
                                ylab = ylab, group.display = group.display)
  if (nzchar(alt.text)) lab.args <- c(lab.args, list(alt = alt.text))
  p <- p + do.call(ggplot2::labs, lab.args) +
    theme_sk_publication(base_size = base_size, base_family = base_family,
                         legend.position = legend.position) +
    ggplot2::scale_y_continuous(expand = ggplot2::expansion(mult = c(if (group.display == "bands") 0.12 else 0.05,
                                                                      if (use.brackets) 0.22 else 0.14)))
  ## Long or numerous x labels run together at the default size; angle
  ## them instead of clipping or overlapping.
  x.levels <- levels(factor(dd[[x.var]]))
  if (length(x.levels) > 6L || (length(x.levels) && max(nchar(x.levels)) > 10L))
    p <- p + ggplot2::theme(axis.text.x = ggplot2::element_text(angle = 45, hjust = 1))
  if (nzchar(alt.text)) attr(p, "sk_alt_text") <- alt.text
  p
}

# Consolidated outputs, partition diagnostics and 3D views (Phase 6C) ---------
#
# These plots are the graphical counterparts of SK_consolidated_table(),
# SK_partition_stability(), SK_group_contrasts() and the EMM covariance
# matrix stored in an SK.generalized object. The 3D views are not
# decoration: each answers a question the 2D figure cannot (see the
# Details of SK_interaction_surface_3d() and SK_bootstrap_3d()).

#' Forest plot: mvnorm and bootstrap intervals side by side
#'
#' Draws, for every level, the estimate with the two interval systems
#' of \code{SK_consolidated_table()} dodged side by side: the
#' mvnorm/emmeans interval (solid, blue) and the parametric bootstrap
#' interval (vermillion). Points are filled with the colour of their
#' Scott-Knott group and the group letter is printed at the right of
#' the intervals, so agreement or disagreement between the two
#' calibrations can be read off level by level.
#'
#' @param x An \code{SK.generalized}, \code{SK.by}, or \code{SK.list}
#'   object, or a table returned by \code{SK_consolidated_table()}
#'   (in which case no new bootstrap is run).
#' @param B,level,seed,ci.type,bca Passed to
#'   \code{SK_consolidated_table()} when \code{x} is an \code{SK}
#'   object.
#' @param base_size Base font size passed to
#'   \code{theme_sk_publication()}.
#' @return A \code{ggplot} object (a list of them for \code{SK.list}).
#'   The consolidated table is stored in the \code{table} attribute.
#' @export
SK_forest_plot <- function(x, B = 999, level = 0.95, seed = NULL,
                           ci.type = c("percentile", "normal", "bca"),
                           bca = TRUE, base_size = 11) {
  ci.type <- match.arg(ci.type)
  if (!requireNamespace("ggplot2", quietly = TRUE)) stop("Package 'ggplot2' is required for SK_forest_plot().")
  if (inherits(x, "SK.list"))
    return(lapply(x$analyses, SK_forest_plot, B = B, level = level, seed = seed,
                  ci.type = ci.type, bca = bca, base_size = base_size))
  tab <- if (inherits(x, "SK.consolidated")) x else
    SK_consolidated_table(x, B = B, level = level, seed = seed,
                          ci.type = ci.type, bca = bca)
  which.vars <- attr(tab, "which.vars")
  by.vars <- attr(tab, "by.vars")
  if (is.null(which.vars)) {
    chr <- names(tab)[vapply(tab, function(z) is.character(z) || is.factor(z), logical(1))]
    which.vars <- setdiff(chr, "group")
    by.vars <- character()
  }
  if (!length(which.vars)) stop("No level columns found in the consolidated table.", call. = FALSE)
  tab$.level <- .sk_make_labels(tab, which.vars)
  tab$.level <- factor(tab$.level, levels = rev(unique(tab$.level)))
  tab$.group <- factor(tab$group, levels = sort(unique(tab$group)))
  n.groups <- nlevels(tab$.group)
  mv <- data.frame(level = tab$.level, lower = tab$lower.mvnorm,
                   upper = tab$upper.mvnorm, type = "mvnorm (emmeans)",
                   stringsAsFactors = FALSE)
  bt <- data.frame(level = tab$.level, lower = tab$lower.boot,
                   upper = tab$upper.boot,
                   type = paste0("bootstrap (", attr(tab, "ci.type"), ")"),
                   stringsAsFactors = FALSE)
  bt <- bt[is.finite(bt$lower) & is.finite(bt$upper), , drop = FALSE]
  long <- rbind(mv, bt)
  long$type <- factor(long$type, levels = unique(long$type))
  xr <- range(c(long$lower, long$upper), finite = TRUE)
  span <- diff(xr)
  if (!is.finite(span) || span <= 0) span <- max(abs(xr), 1)
  tab$.label_x <- xr[2L] + 0.03 * span
  p <- ggplot2::ggplot(tab, ggplot2::aes(x = .data$estimate, y = .data$.level)) +
    ## geom_errorbarh() is deprecated in ggplot2 4.0: geom_errorbar()
    ## with orientation = "y" draws the same horizontal intervals.
    ggplot2::geom_errorbar(data = long,
                            ggplot2::aes(xmin = .data$lower, xmax = .data$upper,
                                         y = .data$level, colour = .data$type),
                            inherit.aes = FALSE,
                            orientation = "y",
                            width = 0.22, linewidth = 0.7,
                            position = ggplot2::position_dodge(width = 0.45)) +
    ggplot2::geom_point(ggplot2::aes(fill = .data$.group), shape = 21,
                        size = 2.8, colour = "black") +
    ggplot2::geom_text(ggplot2::aes(x = .data$.label_x, label = .data$group),
                       hjust = 0, fontface = "bold", size = 3.7) +
    ggplot2::scale_colour_manual(values = stats::setNames(
      c("#0072B2", "#D55E00")[seq_along(levels(long$type))], levels(long$type)),
      name = NULL) +
    ggplot2::scale_fill_manual(values = .sk_sk_palette(n.groups), name = "SK group") +
    ggplot2::scale_x_continuous(expand = ggplot2::expansion(mult = c(0.05, 0.14))) +
    ggplot2::labs(
      title = "Forest plot: mvnorm vs bootstrap intervals",
      subtitle = paste0(attr(tab, "level") * 100, "% intervals",
                        if (all(is.na(tab$B.used))) " (bootstrap intervals unavailable; see the table's boot.note attribute)"
                        else paste0("; bootstrap ", attr(tab, "ci.type"), ", B.used = ",
                                    paste(unique(stats::na.omit(tab$B.used)), collapse = ", "))),
      x = paste0("Estimate (display scale: ", attr(tab, "display.scale"), ")"),
      y = NULL) +
    theme_sk_publication(base_size = base_size)
  if (length(by.vars) && all(by.vars %in% names(tab)))
    p <- p + ggplot2::facet_wrap(stats::as.formula(paste("~", paste(by.vars, collapse = " + "))), scales = "free_y")
  attr(p, "table") <- tab
  p
}

#' Stability heatmap for a partition-stability result
#'
#' Plots the pairwise stability matrix of
#' \code{SK_partition_stability()} as a heatmap: the colour of cell
#' (i, j) is the proportion of bootstrap replicates in which levels i
#' and j fell in the same Scott-Knott group. Cells outlined in black
#' are pairs that share a group in the observed partition; the diagonal
#' is 1 by definition (a level is always in its own group).
#'
#' @param stab An object of class \code{SK.partition.stability}
#'   returned by \code{SK_partition_stability()}.
#' @param base_size Base font size passed to
#'   \code{theme_sk_publication()}.
#' @return A \code{ggplot} object.
#' @export
SK_stability_plot <- function(stab, base_size = 11) {
  if (!requireNamespace("ggplot2", quietly = TRUE)) stop("Package 'ggplot2' is required for SK_stability_plot().")
  if (!inherits(stab, "SK.partition.stability"))
    stop("'stab' must be the result of SK_partition_stability().", call. = FALSE)
  mat <- attr(stab, "matrix")
  facet.vars <- character()
  if (is.matrix(mat)) {
    labels <- attr(stab, "labels")
    og <- attr(stab, "observed.groups")
    ogm <- outer(og, og, "==")
    d <- as.data.frame(as.table(mat), stringsAsFactors = FALSE)
    names(d) <- c("level1", "level2", "stability")
    d$same.group.observed <- ogm[cbind(match(d$level1, labels), match(d$level2, labels))]
    d$is.diag <- d$level1 == d$level2
    exact <- attr(stab, "exact.match")
    sub <- paste0("B = ", attr(stab, "B.used"), " replicates; inner mvnorm calibration mc.B = ",
                  attr(stab, "mc.B"), "; exact-match = ", format(round(exact, 3), nsmall = 3))
  } else {
    facet.vars <- names(stab)[seq_len(match("level1", names(stab)) - 1L)]
    d <- stab[, c(facet.vars, "level1", "level2", "same.group.observed", "stability"), drop = FALSE]
    d$is.diag <- FALSE
    sub <- paste0("B = ", attr(stab, "B.used"), " replicates; inner mvnorm calibration mc.B = ",
                  attr(stab, "mc.B"), "; exact-match per stratum = ",
                  paste(format(round(attr(stab, "exact.match"), 3), nsmall = 3), collapse = ", "))
  }
  lev <- union(d$level1, d$level2)
  d$.l1 <- factor(d$level1, levels = rev(lev))
  d$.l2 <- factor(d$level2, levels = lev)
  d$.lab <- sprintf("%.2f", d$stability)
  p <- ggplot2::ggplot(d, ggplot2::aes(x = .data$.l2, y = .data$.l1, fill = .data$stability)) +
    ggplot2::geom_tile(colour = "white", linewidth = 0.6)
  obs <- d[d$same.group.observed & !d$is.diag, , drop = FALSE]
  if (nrow(obs))
    p <- p + ggplot2::geom_tile(data = obs, ggplot2::aes(x = .data$.l2, y = .data$.l1),
                                fill = NA, colour = "black", linewidth = 1.1)
  p <- p + ggplot2::geom_text(ggplot2::aes(label = .data$.lab), size = 3.2) +
    ggplot2::scale_fill_gradient(low = "white", high = "#0072B2", limits = c(0, 1),
                                 name = "stability") +
    ggplot2::guides(fill = ggplot2::guide_colourbar(barwidth = 12, barheight = 0.8)) +
    ggplot2::labs(title = "Partition stability under parametric bootstrap",
                  subtitle = sub,
                  caption = "Black outline: pair in the same group in the observed partition. Diagonal is 1 by definition.",
                  x = NULL, y = NULL) +
    theme_sk_publication(base_size = base_size) +
    ggplot2::theme(axis.text.x = ggplot2::element_text(angle = 45, hjust = 1))
  if (length(facet.vars))
    p <- p + ggplot2::facet_wrap(stats::as.formula(paste("~", paste(facet.vars, collapse = " + "))))
  p
}

#' Heatmap of the EMM covariance matrix V
#'
#' Plots the covariance matrix \code{V} of the estimated marginal
#' means stored in an \code{SK.generalized} object (or, with
#' \code{type = "correlation"}, the corresponding correlation matrix)
#' as a heatmap with the values printed in the cells. The diagonal of
#' \code{V} holds the variances (squared standard errors); large
#' off-diagonal entries mean the two levels' estimates move together
#' across sampling replicates, which is exactly the information the
#' covariance-aware split calibration uses and a marginal standard
#' error cannot show.
#'
#' There is no H/E statistic in Scott-Knott partitioning, and none is
#' plotted here: the heatmap shows the matrix itself, which is the
#' object the H/E-style summaries of other methods are computed from.
#'
#' @param x An \code{SK.generalized} object (a list of heatmaps for
#'   \code{SK.by} / \code{SK.list}).
#' @param type \code{"covariance"} (default) or \code{"correlation"}.
#' @param base_size Base font size passed to
#'   \code{theme_sk_publication()}.
#' @param digits Significant digits printed in the cells (default 3).
#' @return A \code{ggplot} object (a list of them for \code{SK.by} /
#'   \code{SK.list}). The matrix \code{V}, the correlation matrix and
#'   the condition number are stored as the \code{V},
#'   \code{correlation} and \code{condition} attributes.
#' @export
SK_emm_cov_heatmap <- function(x, type = c("covariance", "correlation"),
                               base_size = 11, digits = 3) {
  type <- match.arg(type)
  if (!requireNamespace("ggplot2", quietly = TRUE)) stop("Package 'ggplot2' is required for SK_emm_cov_heatmap().")
  if (inherits(x, "SK.list"))
    return(lapply(x$analyses, SK_emm_cov_heatmap, type = type, base_size = base_size, digits = digits))
  if (inherits(x, "SK.by"))
    return(lapply(x$strata, SK_emm_cov_heatmap, type = type, base_size = base_size, digits = digits))
  if (!inherits(x, "SK.generalized"))
    stop("SK_emm_cov_heatmap() needs an 'SK.generalized' object (or 'SK.by'/'SK.list').", call. = FALSE)
  V <- x$vcov
  if (is.null(V)) stop("The SK object does not store the EMM covariance matrix.", call. = FALSE)
  labels <- rownames(V)
  if (is.null(labels)) labels <- .sk_make_labels(x$table, .sk_label_vars(x$which))
  M <- if (type == "covariance") V else stats::cov2cor(V)
  ev <- eigen((V + t(V)) / 2, symmetric = TRUE, only.values = TRUE)$values
  cond <- if (min(abs(ev)) <= .Machine$double.eps) Inf else max(abs(ev)) / min(abs(ev))
  d <- as.data.frame(as.table(M), stringsAsFactors = FALSE)
  names(d) <- c("level1", "level2", "value")
  d$.l1 <- factor(d$level1, levels = rev(labels))
  d$.l2 <- factor(d$level2, levels = labels)
  ## Fixed decimals: format(signif(...), scientific = FALSE) expands
  ## near-zero covariances (e.g. 7e-18) into long strings of zeros.
  v <- d$value
  v[abs(v) < 0.5 * 10^(-digits)] <- 0
  d$.lab <- sprintf(paste0("%.", digits, "f"), v)
  ttl <- if (type == "covariance") "EMM covariance matrix V" else "EMM correlation matrix"
  sub <- paste0("analysis scale: ", x$analysis.scale,
                "; condition number = ", format(signif(cond, 3), scientific = FALSE),
                if (type == "covariance") "; diagonal = variances (SE^2)" else "; diagonal = 1")
  p <- ggplot2::ggplot(d, ggplot2::aes(x = .data$.l2, y = .data$.l1, fill = .data$value)) +
    ggplot2::geom_tile(colour = "white", linewidth = 0.6) +
    ggplot2::geom_text(ggplot2::aes(label = .data$.lab), size = 3.2) +
    ggplot2::labs(title = ttl, subtitle = sub, x = NULL, y = NULL) +
    theme_sk_publication(base_size = base_size) +
    ggplot2::theme(axis.text.x = ggplot2::element_text(angle = 45, hjust = 1))
  if (type == "correlation") {
    p <- p + ggplot2::scale_fill_gradient2(low = "#0072B2", mid = "white", high = "#D55E00",
                                           midpoint = 0, limits = c(-1, 1), name = "correlation")
  } else {
    p <- p + ggplot2::scale_fill_gradient2(low = "#0072B2", mid = "white", high = "#D55E00",
                                           midpoint = 0, name = "covariance")
  }
  p <- p + ggplot2::guides(fill = ggplot2::guide_colourbar(barwidth = 12, barheight = 0.8))
  attr(p, "V") <- V
  attr(p, "correlation") <- stats::cov2cor(V)
  attr(p, "condition") <- cond
  p
}

.sk_reconstruct_tree <- function(stat, labels, groups, letters) {
  k <- length(labels)
  stat <- stat[order(stat$Node), , drop = FALSE]
  grp.letter <- tapply(letters, groups, function(z) z[1L])
  nodes <- list()
  edges <- list()
  p <- 0L
  build <- function(range, depth, parent.id) {
    if (length(range) == 1L) {
      id <- paste0("L", range)
      nodes[[length(nodes) + 1L]] <<- data.frame(
        id = id, node = NA_integer_, depth = depth, x = range, y = -depth,
        kind = "leaf", label = paste0(labels[range], " (", letters[range], ")"),
        group = groups[range], W = NA_real_, p.value = NA_real_,
        B.used = NA_integer_, MCSE = NA_real_, Accepted = NA,
        N = 1L, Split = NA_integer_, stringsAsFactors = FALSE)
      if (!is.null(parent.id))
        edges[[length(edges) + 1L]] <<- data.frame(parent = parent.id, child = id,
                                                   stringsAsFactors = FALSE)
      return(list(id = id, x = range))
    }
    p <<- p + 1L
    if (p > nrow(stat))
      stop("Split table is inconsistent with the partition (ran out of tested nodes).", call. = FALSE)
    row <- stat[p, ]
    if (row$N != length(range))
      stop("Split table is inconsistent with the partition (node size mismatch).", call. = FALSE)
    id <- paste0("N", row$Node)
    if (!isTRUE(row$Accepted)) {
      gl <- unname(grp.letter[as.character(groups[range[1L]])])
      nodes[[length(nodes) + 1L]] <<- data.frame(
        id = id, node = row$Node, depth = depth, x = mean(range), y = -depth,
        kind = "terminal",
        label = paste0("group ", gl, ": ", paste(labels[range], collapse = ", "),
                       "\nW = ", format(signif(row$W, 3)), ", p = ", format(signif(row$P.value, 3)),
                       "\nB = ", row$B.used, ", MCSE = ", format(signif(row$MCSE, 3))),
        group = groups[range[1L]], W = row$W, p.value = row$P.value,
        B.used = row$B.used, MCSE = row$MCSE, Accepted = FALSE,
        N = row$N, Split = row$Split, stringsAsFactors = FALSE)
      if (!is.null(parent.id))
        edges[[length(edges) + 1L]] <<- data.frame(parent = parent.id, child = id,
                                                   stringsAsFactors = FALSE)
      return(list(id = id, x = mean(range)))
    }
    left <- build(range[seq_len(row$Split)], depth + 1L, id)
    right <- build(range[(row$Split + 1L):length(range)], depth + 1L, id)
    x <- mean(c(left$x, right$x))
    nodes[[length(nodes) + 1L]] <<- data.frame(
      id = id, node = row$Node, depth = depth, x = x, y = -depth,
      kind = "split",
      label = paste0("Node ", row$Node,
                     "\nW = ", format(signif(row$W, 3)), ", p = ", format(signif(row$P.value, 3)),
                     "\nB = ", row$B.used, ", MCSE = ", format(signif(row$MCSE, 3))),
      group = NA_integer_, W = row$W, p.value = row$P.value,
      B.used = row$B.used, MCSE = row$MCSE, Accepted = TRUE,
      N = row$N, Split = row$Split, stringsAsFactors = FALSE)
    if (!is.null(parent.id))
      edges[[length(edges) + 1L]] <<- data.frame(parent = parent.id, child = id,
                                                 stringsAsFactors = FALSE)
    list(id = id, x = x)
  }
  if (k == 1L || nrow(stat) == 0L) {
    nodes[[1L]] <- data.frame(
      id = "N0", node = NA_integer_, depth = 0, x = mean(seq_len(k)), y = 0,
      kind = "terminal",
      label = paste0("group ", letters[1L], ": ", paste(labels, collapse = ", "),
                     "\n(no split tested)"),
      group = groups[1L], W = NA_real_, p.value = NA_real_, B.used = NA_integer_,
      MCSE = NA_real_, Accepted = NA, N = k, Split = NA_integer_,
      stringsAsFactors = FALSE)
    return(list(nodes = nodes[[1L]],
                edges = data.frame(parent = character(), child = character())))
  }
  build(seq_len(k), 0L, NULL)
  nodes <- do.call(rbind, nodes)
  edges <- if (length(edges)) do.call(rbind, edges) else
    data.frame(parent = character(), child = character())
  key <- stats::setNames(seq_len(nrow(nodes)), nodes$id)
  edges$x <- nodes$x[key[edges$parent]]
  edges$y <- nodes$y[key[edges$parent]]
  edges$xend <- nodes$x[key[edges$child]]
  edges$yend <- nodes$y[key[edges$child]]
  list(nodes = nodes, edges = edges)
}

#' Split tree with node statistics
#'
#' Draws the recursive partition as a tree: circles are accepted
#' splits, squares are nodes that were tested but not split (terminal
#' groups), and dots are single levels. Every tested node is labelled
#' with its split statistic \code{W}, p-value, \code{B.used} and MCSE
#' from the \code{stat} table of the \code{SK} object, so the tree is
#' the graphical form of that table, not a new calculation.
#'
#' @param x An \code{SK.generalized} object (a list of trees for
#'   \code{SK.by} / \code{SK.list}).
#' @param base_size Base font size passed to
#'   \code{theme_sk_publication()}.
#' @return A \code{ggplot} object (a list of them for \code{SK.by} /
#'   \code{SK.list}). The reconstructed \code{nodes} and \code{edges}
#'   data frames are stored as attributes.
#' @export
SK_split_tree <- function(x, base_size = 11) {
  if (!requireNamespace("ggplot2", quietly = TRUE)) stop("Package 'ggplot2' is required for SK_split_tree().")
  if (inherits(x, "SK.list"))
    return(lapply(x$analyses, SK_split_tree, base_size = base_size))
  if (inherits(x, "SK.by"))
    return(lapply(x$strata, SK_split_tree, base_size = base_size))
  if (!inherits(x, "SK.generalized"))
    stop("SK_split_tree() needs an 'SK.generalized' object (or 'SK.by'/'SK.list').", call. = FALSE)
  stat <- x$stat
  tab <- x$table
  labels <- .sk_make_labels(tab, .sk_label_vars(x$which))
  groups <- as.integer(tab$SK.numeric.group)
  letters <- as.character(tab$Group)
  tree <- .sk_reconstruct_tree(stat, labels, groups, letters)
  nodes <- tree$nodes
  edges <- tree$edges
  k <- length(labels)
  p <- ggplot2::ggplot()
  if (nrow(edges))
    p <- p + ggplot2::geom_segment(data = edges,
                                   ggplot2::aes(x = .data$x, y = .data$y,
                                                xend = .data$xend, yend = .data$yend),
                                   colour = "grey45", linewidth = 0.6)
  sp <- nodes[nodes$kind == "split", , drop = FALSE]
  tm <- nodes[nodes$kind == "terminal", , drop = FALSE]
  lf <- nodes[nodes$kind == "leaf", , drop = FALSE]
  if (nrow(sp))
    p <- p + ggplot2::geom_point(data = sp, ggplot2::aes(x = .data$x, y = .data$y),
                                 shape = 21, size = 4, fill = "#0072B2", colour = "black")
  if (nrow(tm))
    p <- p + ggplot2::geom_point(data = tm, ggplot2::aes(x = .data$x, y = .data$y),
                                 shape = 22, size = 4.5, fill = "#E69F00", colour = "black")
  if (nrow(lf))
    p <- p + ggplot2::geom_point(data = lf, ggplot2::aes(x = .data$x, y = .data$y),
                                 shape = 21, size = 2.5, fill = "white", colour = "black")
  nl <- nodes[nodes$kind != "leaf", , drop = FALSE]
  if (nrow(nl)) {
    ## Labels of non-root nodes are aligned outwards (away from the
    ## edge that joins them to their parent), so the edge does not run
    ## through the text.
    if (nrow(edges)) {
      par.id <- edges$parent[match(nl$id, edges$child)]
      par.x <- nodes$x[match(par.id, nodes$id)]
      nl$.hjust <- ifelse(is.na(par.x), 0.5, ifelse(nl$x < par.x, 1, 0))
      nl$.hx <- nl$x + ifelse(is.na(par.x), 0, ifelse(nl$x < par.x, -0.12, 0.12))
    } else {
      nl$.hjust <- 0.5
      nl$.hx <- nl$x
    }
    p <- p + ggplot2::geom_text(data = nl,
                                ggplot2::aes(x = .data$.hx, y = .data$y, label = .data$label,
                                             hjust = .data$.hjust),
                                vjust = -0.6, size = 3, lineheight = 0.95)
  }
  if (nrow(lf))
    p <- p + ggplot2::geom_text(data = lf,
                                ggplot2::aes(x = .data$x, y = .data$y, label = .data$label),
                                vjust = 1.7, size = 3.2)
  n.tested <- if (is.data.frame(stat)) nrow(stat) else 0L
  n.acc <- if (n.tested) sum(stat$Accepted) else 0L
  p <- p +
    ggplot2::scale_x_continuous(breaks = seq_len(k), labels = NULL, name = NULL) +
    ggplot2::scale_y_continuous(name = "depth",
                                breaks = -seq(0, max(nodes$depth))) +
    ggplot2::coord_cartesian(ylim = c(min(nodes$y) - 0.45, 0.9),
                             xlim = c(0.0, k + 1.0)) +
    ggplot2::labs(
      title = "Scott-Knott split tree",
      subtitle = paste0("engine = ", x$engine, "; ", n.tested, " tested node(s), ",
                        n.acc, " accepted split(s)"),
      caption = "Circles: accepted splits; squares: tested but not split (terminal groups); dots: levels.") +
    theme_sk_publication(base_size = base_size) +
    ggplot2::theme(axis.text.y = ggplot2::element_blank(),
                   axis.ticks.y = ggplot2::element_blank(),
                   axis.ticks.x = ggplot2::element_blank(),
                   panel.grid = ggplot2::element_blank())
  attr(p, "nodes") <- nodes
  attr(p, "edges") <- edges
  p
}

#' Plot of contrasts between Scott-Knott groups
#'
#' Forest plot of the group contrasts from
#' \code{SK_group_contrasts()}: one row per pair of groups, with the
#' confidence interval and a dashed line at zero (no difference).
#' Points are coloured by whether the normal-approximation p-value is
#' below 0.05. With a single group there is nothing to contrast, and
#' the plot says so instead of drawing an empty panel.
#'
#' @param x An \code{SK.generalized}, \code{SK.by}, or \code{SK.list}
#'   object, or a table returned by \code{SK_group_contrasts()}.
#' @param level Confidence level, passed to
#'   \code{SK_group_contrasts()} when \code{x} is an \code{SK} object
#'   (default 0.95).
#' @param base_size Base font size passed to
#'   \code{theme_sk_publication()}.
#' @return A \code{ggplot} object (a list of them for \code{SK.list}).
#' @export
SK_contrast_plot <- function(x, level = 0.95, base_size = 11) {
  if (!requireNamespace("ggplot2", quietly = TRUE)) stop("Package 'ggplot2' is required for SK_contrast_plot().")
  if (inherits(x, "SK.list"))
    return(lapply(x$analyses, SK_contrast_plot, level = level, base_size = base_size))
  ct <- if (inherits(x, "SK.group.contrasts")) x else SK_group_contrasts(x, level = level)
  scale <- attr(ct, "scale")
  if (is.null(scale)) scale <- "link"
  if (!nrow(ct)) {
    p <- ggplot2::ggplot() +
      ggplot2::annotate("text", x = 0, y = 0,
                        label = "A single Scott-Knott group was found,\nso there are no between-group contrasts.",
                        size = 4) +
      ggplot2::labs(title = "Contrasts between Scott-Knott groups") +
      theme_sk_publication(base_size = base_size) +
      ggplot2::theme(axis.text = ggplot2::element_blank(),
                     axis.ticks = ggplot2::element_blank(),
                     panel.grid = ggplot2::element_blank())
    attr(p, "contrasts") <- ct
    return(p)
  }
  ct$.contrast <- paste0(ct$label1, " - ", ct$label2)
  ct$.contrast <- factor(ct$.contrast, levels = rev(unique(ct$.contrast)))
  ct$.sig <- ifelse(!is.na(ct$p.value) & ct$p.value < 0.05, "p < 0.05", "p >= 0.05")
  ct$.sig <- factor(ct$.sig, levels = c("p < 0.05", "p >= 0.05"))
  facet.vars <- names(ct)[seq_len(match("group1", names(ct)) - 1L)]
  p <- ggplot2::ggplot(ct, ggplot2::aes(x = .data$estimate, y = .data$.contrast)) +
    ggplot2::geom_vline(xintercept = 0, linetype = "dashed", colour = "grey40") +
    ggplot2::geom_errorbar(ggplot2::aes(xmin = .data$lower, xmax = .data$upper,
                                         colour = .data$.sig),
                            orientation = "y",
                            width = 0.25, linewidth = 0.7) +
    ggplot2::geom_point(ggplot2::aes(colour = .data$.sig), size = 2.8) +
    ggplot2::scale_colour_manual(values = c("p < 0.05" = "#D55E00", "p >= 0.05" = "#0072B2"),
                                 name = NULL) +
    ggplot2::labs(title = "Contrasts between Scott-Knott groups",
                  subtitle = paste0(attr(ct, "level") * 100, "% intervals; analysis scale: ", scale),
                  x = paste0("group-mean difference (", scale, " scale)"),
                  y = NULL) +
    theme_sk_publication(base_size = base_size)
  if (length(facet.vars))
    p <- p + ggplot2::facet_wrap(stats::as.formula(paste("~", paste(facet.vars, collapse = " + "))), scales = "free_y")
  attr(p, "contrasts") <- ct
  p
}

## Axis label for a persp() fallback: persp() draws its own axis labels
## on top of the tick labels when the axis is diagonal, so the label is
## placed beyond the far end of the axis instead, rotated along the
## projected axis direction (never upside down). `from`/`to` are
## c(x, y, z) triples in data coordinates.
.sk_persp_axis_label <- function(pmat, from, to, label) {
  p0 <- grDevices::trans3d(from[1L], from[2L], from[3L], pmat)
  p1 <- grDevices::trans3d(to[1L], to[2L], to[3L], pmat)
  dx <- p1$x - p0$x
  dy <- p1$y - p0$y
  len <- sqrt(dx^2 + dy^2)
  if (!is.finite(len) || len <= 0) return(invisible(NULL))
  ang <- atan2(dy, dx) * 180 / pi
  if (ang > 90) ang <- ang - 180
  if (ang < -90) ang <- ang + 180
  ## The label may reach past the top of the plot region; allow drawing
  ## into the figure margins (restored afterwards).
  old.par <- graphics::par(xpd = TRUE)
  on.exit(graphics::par(old.par), add = TRUE)
  graphics::text(p1$x + 0.15 * dx, p1$y + 0.15 * dy, labels = label, srt = ang)
  invisible(NULL)
}

.sk_surface_static <- function(dose.seq, zmat, levs, obs, trt, dose, type, seed) {
  k <- length(levs)
  n.grid <- length(dose.seq)
  pal <- .sk_sk_palette(k)
  zlim <- range(c(zmat, if (!is.null(obs)) obs$y), finite = TRUE)
  if (!all(is.finite(zlim))) zlim <- range(zmat, finite = TRUE)
  pad <- 0.08 * diff(zlim)
  zlim <- zlim + c(-pad, pad)
  zlab <- if (type == "response") "fitted response" else "linear predictor"
  pmat <- graphics::persp(dose.seq, seq_len(k), zmat, theta = -35, phi = 25,
                          xlab = dose, ylab = trt, zlab = "",
                          zlim = zlim, ticktype = "detailed",
                          col = "transparent", border = NA)
  .sk_persp_axis_label(pmat, c(dose.seq[1L], 1, zlim[1L]),
                       c(dose.seq[1L], 1, zlim[2L]), zlab)
  for (j in seq_len(k)) {
    for (i in seq_len(n.grid - 1L)) {
      quad <- rbind(c(dose.seq[i], j - 0.18, zmat[i, j]),
                    c(dose.seq[i + 1L], j - 0.18, zmat[i + 1L, j]),
                    c(dose.seq[i + 1L], j + 0.18, zmat[i + 1L, j]),
                    c(dose.seq[i], j + 0.18, zmat[i, j]))
      pr <- grDevices::trans3d(quad[, 1L], quad[, 2L], quad[, 3L], pmat)
      graphics::polygon(pr$x, pr$y,
                        col = grDevices::adjustcolor(pal[j], alpha.f = 0.55), border = NA)
    }
    e1 <- grDevices::trans3d(dose.seq, rep(j - 0.18, n.grid), zmat[, j], pmat)
    e2 <- grDevices::trans3d(dose.seq, rep(j + 0.18, n.grid), zmat[, j], pmat)
    graphics::lines(e1$x, e1$y, col = pal[j], lwd = 1.2)
    graphics::lines(e2$x, e2$y, col = pal[j], lwd = 1.2)
  }
  if (!is.null(obs)) {
    jit <- .sk_with_seed(seed, stats::runif(nrow(obs), -0.06, 0.06))
    po <- grDevices::trans3d(obs$dose, obs$trt.idx + jit, obs$y, pmat)
    graphics::points(po$x, po$y, pch = 16, cex = 0.6,
                     col = grDevices::adjustcolor("black", alpha.f = 0.6))
  }
  graphics::legend("topright", legend = levs,
                   fill = grDevices::adjustcolor(pal, alpha.f = 0.55),
                   border = pal, title = trt, bty = "n", cex = 0.9)
  invisible(pmat)
}

#' 3D interaction surface: treatment x dose x response
#'
#' Draws the fitted response surface of a treatment-by-dose
#' interaction as one ribbon per treatment level over the dose range,
#' with the observed responses as points. The question this answers,
#' which a 2D trace plot cannot, is how the dose-response surfaces of
#' the treatments compare jointly over the whole dose range: whether
#' they stay parallel (no interaction), diverge, or cross, and where
#' the crossings happen. In 2D the traces overlap and crossings are
#' hard to place; in 3D the ribbons and the raw data cloud are visible
#' together and can be rotated.
#'
#' The ribbons are the fitted values of \code{model} on a dose grid
#' (one ribbon per treatment level, not an interpolated surface
#' between treatments, which would be meaningless for a factor). The
#' plot is therefore a model display, not data: it shows what the
#' fitted interaction implies, and the observed points show how far
#' the data sit from it.
#'
#' @param model A fitted \code{lm} or \code{glm} with a
#'   \code{trt:dose} interaction term.
#' @param trt Name of the treatment factor in the model frame.
#' @param dose Name of the numeric dose variable in the model frame.
#' @param n.grid Number of dose grid points per ribbon (default 25).
#' @param type Scale of the fitted values: \code{"response"} (default)
#'   or \code{"link"}.
#' @param interactive Logical; with \code{TRUE} (default) an
#'   interactive \code{plotly} widget is returned when \code{plotly}
#'   is installed, and the static base-graphics fallback is drawn
#'   (with a warning) when it is not. With \code{FALSE} the static
#'   fallback is always drawn on the current graphics device.
#' @param seed Seed for the small jitter applied to the observed
#'   points across the ribbon width (default 1).
#' @return Invisibly, a data frame with the fitted grid (\code{trt},
#'   \code{dose}, \code{fitted}); interactively, the \code{plotly}
#'   object is returned visibly with the same grid in its \code{grid}
#'   attribute. The static fallback draws on the current device and
#'   returns the grid invisibly.
#' @export
SK_interaction_surface_3d <- function(model, trt, dose, n.grid = 25,
                                      type = c("response", "link"),
                                      interactive = TRUE, seed = 1) {
  type <- match.arg(type)
  if (!inherits(model, c("lm", "glm")))
    stop("SK_interaction_surface_3d() needs a fitted 'lm' or 'glm' model.", call. = FALSE)
  mf <- tryCatch(stats::model.frame(model), error = function(e) NULL)
  if (is.null(mf)) stop("Could not recover the model frame.", call. = FALSE)
  if (!trt %in% names(mf)) stop("'", trt, "' was not found in the model frame.", call. = FALSE)
  if (!dose %in% names(mf)) stop("'", dose, "' was not found in the model frame.", call. = FALSE)
  if (!is.factor(mf[[trt]])) stop("'", trt, "' must be a factor in the model frame.", call. = FALSE)
  if (!is.numeric(mf[[dose]])) stop("'", dose, "' must be numeric in the model frame.", call. = FALSE)
  tl <- attr(stats::terms(model), "term.labels")
  has.inter <- any(grepl(":", tl, fixed = TRUE) &
                   grepl(trt, tl, fixed = TRUE) & grepl(dose, tl, fixed = TRUE))
  if (!has.inter)
    warning("The model has no '", trt, ":", dose, "' interaction term; the ribbons will be parallel (no interaction to show).", call. = FALSE)
  resp <- tryCatch(stats::model.response(mf), error = function(e) NULL)
  if (!is.null(resp) && !is.numeric(resp)) resp <- NULL
  levs <- levels(mf[[trt]])
  k <- length(levs)
  n.grid <- as.integer(n.grid)[1L]
  if (!is.finite(n.grid) || n.grid < 2L) stop("'n.grid' must be an integer >= 2.", call. = FALSE)
  dose.seq <- seq(min(mf[[dose]], na.rm = TRUE), max(mf[[dose]], na.rm = TRUE),
                  length.out = n.grid)
  grid <- expand.grid(trt = levs, dose = dose.seq, stringsAsFactors = FALSE)
  names(grid) <- c(trt, dose)
  grid[[trt]] <- factor(grid[[trt]], levels = levs)
  grid$fitted <- as.numeric(stats::predict(model, newdata = grid, type = type))
  zmat <- matrix(NA_real_, nrow = n.grid, ncol = k)
  for (j in seq_len(k)) zmat[, j] <- grid$fitted[grid[[trt]] == levs[j]]
  obs <- if (!is.null(resp)) {
    data.frame(dose = as.numeric(mf[[dose]]),
               trt.idx = as.integer(mf[[trt]]), y = as.numeric(resp))
  } else NULL
  if (isTRUE(interactive)) {
    if (!requireNamespace("plotly", quietly = TRUE)) {
      warning("Package 'plotly' is not installed; drawing the static fallback instead.", call. = FALSE)
      .sk_surface_static(dose.seq, zmat, levs, obs, trt, dose, type, seed)
      return(invisible(grid))
    }
    pal <- .sk_sk_palette(k)
    p <- plotly::plot_ly()
    for (j in seq_len(k)) {
      p <- plotly::add_surface(p, x = dose.seq, y = c(j - 0.18, j + 0.18),
                               z = rbind(zmat[, j], zmat[, j]),
                               name = levs[j], showscale = FALSE,
                               colorscale = list(c(0, pal[j]), c(1, pal[j])),
                               opacity = 0.85)
    }
    if (!is.null(obs)) {
      jit <- .sk_with_seed(seed, stats::runif(nrow(obs), -0.06, 0.06))
      p <- plotly::add_markers(p, x = obs$dose, y = obs$trt.idx + jit, z = obs$y,
                               name = "observed",
                               marker = list(size = 3, color = "black", opacity = 0.6))
    }
    p <- plotly::layout(p,
                        scene = list(
                          xaxis = list(title = dose),
                          yaxis = list(title = trt, tickvals = seq_len(k), ticktext = levs),
                          zaxis = list(title = if (type == "response") "fitted response" else "linear predictor")),
                        title = paste0("Interaction surface: ", trt, " x ", dose))
    attr(p, "grid") <- grid
    return(p)
  }
  .sk_surface_static(dose.seq, zmat, levs, obs, trt, dose, type, seed)
  invisible(grid)
}

.sk_boot3d_static <- function(draws, labels, groups, display.scale) {
  k <- nrow(draws)
  B.used <- ncol(draws)
  if (!is.null(groups)) {
    gl <- sort(unique(groups))
    pal <- .sk_sk_palette(length(gl))
    col.idx <- match(groups, gl)
  } else {
    pal <- .sk_sk_palette(k)
    col.idx <- seq_len(k)
  }
  zlim <- range(draws, finite = TRUE)
  pad <- 0.08 * diff(zlim)
  zlim <- zlim + c(-pad, pad)
  zlab <- paste0("bootstrap EMM (", display.scale, " scale)")
  pmat <- graphics::persp(seq_len(k), seq_len(B.used), draws, theta = -35, phi = 25,
                          xlab = "level", ylab = "replicate", zlab = "EMM",
                          zlim = zlim, ticktype = "detailed",
                          col = "transparent", border = NA)
  ## Short axis labels: persp() draws its own labels on top of the tick
  ## labels when the axis is diagonal, so the long labels live in the
  ## title instead of on the axes.
  graphics::title(main = paste0("Bootstrap EMMs (", display.scale,
                                " scale) by level and replicate"))
  for (l in seq_len(k)) {
    pr <- grDevices::trans3d(rep(l, B.used), seq_len(B.used), draws[l, ], pmat)
    graphics::points(pr$x, pr$y, pch = 16, cex = 0.45,
                     col = grDevices::adjustcolor(pal[col.idx[l]], alpha.f = 0.55))
  }
  if (!is.null(groups)) {
    gl <- sort(unique(groups))
    graphics::legend("topright", legend = paste0("group ", gl),
                     fill = grDevices::adjustcolor(pal[seq_along(gl)], alpha.f = 0.55),
                     border = pal[seq_along(gl)], title = "SK group", bty = "n", cex = 0.85)
  } else {
    graphics::legend("topright", legend = labels,
                     fill = grDevices::adjustcolor(pal[col.idx], alpha.f = 0.55),
                     border = pal[col.idx], title = "level", bty = "n", cex = 0.85)
  }
  invisible(pmat)
}

#' Interactive 3D view of the bootstrap distribution of the EMMs
#'
#' Plots every bootstrap draw of every level's estimated marginal
#' mean as a point in 3D: level on the x axis, bootstrap replicate on
#' the y axis, bootstrapped mean on the z axis, coloured by
#' Scott-Knott group. The question this answers, which marginal 2D
#' intervals cannot, is whether the bootstrap clouds of different
#' levels move together across replicates: the clouds are elongated
#' along the replicate axis when the levels' bootstrap means are
#' positively correlated (the covariance in \code{V} made visible),
#' so a split between two levels can be stable even when their
#' marginal intervals overlap. Rotating the cloud shows the joint
#' structure; a 2D interval plot shows only the marginals.
#'
#' @param x An \code{SK.generalized} object, or a table returned by
#'   \code{SK_bootstrap_ci()} (in which case points are coloured by
#'   level, since no groups are stored).
#' @param B,level,seed Passed to \code{SK_bootstrap_ci()} when \code{x}
#'   is an \code{SK} object (default \code{B = 499}).
#' @param interactive Logical; with \code{TRUE} (default) an
#'   interactive \code{plotly} widget is returned when \code{plotly}
#'   is installed, and the static base-graphics fallback is drawn
#'   (with a warning) when it is not. With \code{FALSE} the static
#'   fallback is always drawn on the current graphics device.
#' @return Invisibly, the bootstrap draws matrix (levels by
#'   replicates); interactively, the \code{plotly} object is returned
#'   visibly with the draws in its \code{draws} attribute and the
#'   level labels in its \code{labels} attribute.
#' @export
SK_bootstrap_3d <- function(x, B = 499, level = 0.95, seed = NULL,
                            interactive = TRUE) {
  if (inherits(x, "SK.bootstrap.ci")) {
    draws <- attr(x, "boot.draws")
    labels <- as.character(x$level)
    groups <- NULL
    display.scale <- attr(x, "display.scale")
  } else if (inherits(x, "SK.generalized")) {
    if (!.sk_boot_supported(x$model))
      stop("SK_bootstrap_3d() needs bootstrap draws (SK_bootstrap_ci), which supports ",
           "lm/glm/negbin/lmerMod/glmerMod models, not class '",
           paste(class(x$model), collapse = "/"), "'.", call. = FALSE)
    ci <- SK_bootstrap_ci(x$model, which = x$which, by = x$by, B = B, level = level,
                          seed = seed, averaging.scale = x$averaging.scale,
                          display.scale = x$display.scale, bca = FALSE)
    draws <- attr(ci, "boot.draws")
    labels <- .sk_make_labels(x$table, .sk_label_vars(x$which))
    full <- .sk_consolidated_labels(x$table, .sk_label_vars(x$which),
                                    if (is.null(x$by)) character() else x$by)
    ii <- match(full, ci$level)
    if (anyNA(ii) || is.null(draws))
      stop("Bootstrap draws do not match the SK table levels.", call. = FALSE)
    draws <- draws[ii, , drop = FALSE]
    groups <- as.character(x$table$Group)
    display.scale <- x$display.scale
  } else {
    stop("SK_bootstrap_3d() needs an 'SK.generalized' object or a table from SK_bootstrap_ci().", call. = FALSE)
  }
  if (is.null(draws) || !nrow(draws) || !ncol(draws))
    stop("No bootstrap draws are available.", call. = FALSE)
  k <- nrow(draws)
  B.used <- ncol(draws)
  if (isTRUE(interactive)) {
    if (!requireNamespace("plotly", quietly = TRUE)) {
      warning("Package 'plotly' is not installed; drawing the static fallback instead.", call. = FALSE)
      .sk_boot3d_static(draws, labels, groups, display.scale)
      return(invisible(draws))
    }
    long <- data.frame(
      level.idx = rep(seq_len(k), times = B.used),
      rep = rep(seq_len(B.used), each = k),
      value = as.numeric(draws),
      col = if (!is.null(groups)) rep(groups, times = B.used) else rep(labels, times = B.used),
      stringsAsFactors = FALSE)
    pal <- if (!is.null(groups)) .sk_sk_palette(length(unique(groups))) else .sk_sk_palette(k)
    p <- plotly::plot_ly(long, x = ~level.idx, y = ~rep, z = ~value, color = ~col,
                         colors = pal, type = "scatter3d", mode = "markers",
                         marker = list(size = 2.5, opacity = 0.6))
    p <- plotly::layout(p,
                        scene = list(
                          xaxis = list(title = "level", tickvals = seq_len(k), ticktext = labels),
                          yaxis = list(title = "bootstrap replicate"),
                          zaxis = list(title = paste0("bootstrap EMM (", display.scale, " scale)"))),
                        title = "Bootstrap distribution of the EMMs")
    attr(p, "draws") <- draws
    attr(p, "labels") <- labels
    return(p)
  }
  .sk_boot3d_static(draws, labels, groups, display.scale)
  invisible(draws)
}
