# Generalized Scott-Knott engine -------------------------------------------------
#
# This file implements covariance-aware Scott-Knott partitioning for estimated
# marginal means. It is intentionally independent from MaxValue(), which remains
# available for the historical ANOVA/MSE implementation.

.sk_group_letters <- function(k) {
  k <- as.integer(k)
  one <- function(n) {
    out <- character()
    while (n > 0L) {
      n <- n - 1L
      out <- c(letters[(n %% 26L) + 1L], out)
      n <- n %/% 26L
    }
    paste0(out, collapse = "")
  }
  vapply(k, one, character(1))
}

.sk_mvn_draw <- function(B, V) {
  V <- as.matrix(V)
  V <- (V + t(V)) / 2
  ee <- eigen(V, symmetric = TRUE)
  tol <- max(abs(ee$values), 1) * .Machine$double.eps * 100
  if (min(ee$values) < -sqrt(.Machine$double.eps) * max(abs(ee$values), 1)) {
    warning("The EMM covariance matrix is not positive semidefinite within numerical tolerance; negative eigenvalues were truncated for MVN calibration. Inspect SK_diagnostics().",
            call. = FALSE)
  }
  vals <- ifelse(ee$values < tol, 0, ee$values)
  A <- ee$vectors %*% diag(sqrt(pmax(vals, 0)), nrow = length(vals))
  Z <- matrix(stats::rnorm(B * nrow(V)), nrow = B, ncol = nrow(V))
  Z %*% t(A)
}

.sk_candidate_matrix <- function(n) {
  if (n < 2L) return(matrix(numeric(), 0L, n))
  C <- matrix(0, nrow = n - 1L, ncol = n)
  for (j in seq_len(n - 1L)) {
    C[j, seq_len(j)] <- 1 / j
    C[j, (j + 1L):n] <- -1 / (n - j)
  }
  C
}

.sk_candidate_stats <- function(theta, V, split.criterion = c("wald", "between")) {
  split.criterion <- match.arg(split.criterion)
  theta <- as.numeric(theta)
  V <- as.matrix(V)
  V <- (V + t(V)) / 2
  n <- length(theta)
  if (n < 2L) return(data.frame())
  if (!all(dim(V) == c(n, n))) stop("Dimension of V does not match theta.")

  j <- seq_len(n - 1L)
  cs <- cumsum(theta)
  total.theta <- cs[n]
  left.sum <- cs[j]
  right.sum <- total.theta - left.sum
  delta <- left.sum / j - right.sum / (n - j)

  # Efficient c'Vc for every contiguous two-group contrast.  After ordering,
  # prefix[j] is the sum of the j x j upper-left covariance block.
  prefix <- numeric(n)
  prefix[1L] <- V[1L, 1L]
  if (n > 1L) {
    for (k in 2L:n) {
      prefix[k] <- prefix[k - 1L] + 2 * sum(V[k, seq_len(k - 1L)]) + V[k, k]
    }
  }
  rows.prefix <- cumsum(rowSums(V))
  total.V <- sum(V)
  left.V <- prefix[j]
  cross.V <- rows.prefix[j] - left.V
  right.V <- total.V - left.V - 2 * cross.V
  vars <- left.V / j^2 + right.V / (n - j)^2 -
    2 * cross.V / (j * (n - j))
  vars <- pmax(vars, .Machine$double.eps)
  W <- delta^2 / vars
  se <- sqrt(vars)

  between <- left.sum^2 / j + right.sum^2 / (n - j) - total.theta^2 / n
  objective <- if (split.criterion == "wald") W else between

  data.frame(split = j, delta = delta, SE = se, W = W,
             objective = objective, stringsAsFactors = FALSE)
}

.sk_effect_value <- function(delta, theta, effect.scale = c("absolute", "relative")) {
  effect.scale <- match.arg(effect.scale)
  if (effect.scale == "absolute") return(abs(delta))
  denom <- max(abs(mean(theta)), sqrt(.Machine$double.eps))
  abs(delta) / denom
}

.sk_with_seed <- function(seed, code) {
  if (is.null(seed)) return(force(code))
  had <- exists(".Random.seed", envir = .GlobalEnv, inherits = FALSE)
  if (had) old <- get(".Random.seed", envir = .GlobalEnv, inherits = FALSE)
  on.exit({
    if (had) assign(".Random.seed", old, envir = .GlobalEnv)
    else if (exists(".Random.seed", envir = .GlobalEnv, inherits = FALSE))
      rm(".Random.seed", envir = .GlobalEnv)
  }, add = TRUE)
  set.seed(seed)
  force(code)
}

.sk_estimate_column <- function(x) {
  preferred <- c("emmean", "response", "prob", "rate", "mean", "mu",
                 "sigma", "nu", "tau")
  hit <- preferred[preferred %in% names(x)]
  if (length(hit)) return(hit[1L])
  excluded <- c("SE", "df", "lower.CL", "upper.CL", "asymp.LCL", "asymp.UCL",
                "t.ratio", "z.ratio", "p.value")
  num <- names(x)[vapply(x, is.numeric, logical(1))]
  num <- setdiff(num, excluded)
  if (!length(num)) stop("Unable to identify the estimated marginal mean column.")
  num[1L]
}

.sk_ci_columns <- function(x) {
  lo <- c("lower.CL", "asymp.LCL", "lower.HPD")
  hi <- c("upper.CL", "asymp.UCL", "upper.HPD")
  lo <- lo[lo %in% names(x)]
  hi <- hi[hi %in% names(x)]
  list(lower = if (length(lo)) lo[1L] else NULL,
       upper = if (length(hi)) hi[1L] else NULL)
}

.sk_label_vars <- function(which) {
  unique(all.vars(stats::as.formula(paste("~", which))))
}

.sk_make_labels <- function(df, vars) {
  vars <- vars[vars %in% names(df)]
  if (!length(vars)) return(rownames(df))
  apply(df[, vars, drop = FALSE], 1L, function(z) paste(z, collapse = ":"))
}

.sk_regrid_response <- function(emm) {
  tryCatch(emmeans::regrid(emm, transform = "response"), error = function(e) emm)
}

.sk_replicates <- function(model, vars, target.df) {
  if (!length(vars)) return(rep(NA_integer_, nrow(target.df)))
  mf <- tryCatch(stats::model.frame(model), error = function(e) NULL)
  if (is.null(mf) || !all(vars %in% names(mf))) return(rep(NA_integer_, nrow(target.df)))
  key <- interaction(mf[, vars, drop = FALSE], drop = TRUE, lex.order = TRUE)
  counts <- table(key)
  tkey <- interaction(target.df[, vars, drop = FALSE], drop = TRUE, lex.order = TRUE)
  as.integer(counts[as.character(tkey)])
}

#' Extract a tidy Scott-Knott result table
#'
#' This is the reproducible text version of an \code{SK_plot()} figure:
#' the same estimates, intervals and group letters the figure draws,
#' as a data frame. For an \code{SK.list} (e.g. from
#' \code{SK_interaction()} with several simple effects) it returns a
#' named list with one table per analysis; for \code{SK.by} the table
#' carries the stratum columns, so each facet panel and trace level can
#' be read off directly. Legacy \code{SK} objects return the means and
#' letter columns only (no standard errors or intervals are stored in
#' the object); the plotted intervals for those come from the object's
#' internal information and are not in the table.
#' @param x An `SK`, `SK.generalized`, `SK.by`, or `SK.list` object.
#' @param ... Additional arguments (currently unused).
#' @return A data frame (or a named list of data frames for `SK.list`)
#'   with the plotted estimates, standard errors, confidence intervals
#'   and Scott-Knott group letters; see Details for the legacy exception.
#' @export
SK_table <- function(x, ...) {
  if (inherits(x, "SK.list"))
    return(lapply(x$analyses, SK_table, ...))
  if (inherits(x, "SK.by")) return(x$table)
  if (inherits(x, "SK.generalized")) return(x$table)
  if (inherits(x, "SK")) return(x$out$Result)
  stop("Use only with 'SK' objects.")
}

.sk_group_contrasts_one <- function(z, level) {
  if (!inherits(z, "SK.generalized"))
    stop("SK_group_contrasts() needs an 'SK.generalized' object ",
         "(or 'SK.by'/'SK.list').", call. = FALSE)
  tab <- z$table
  theta <- as.numeric(tab$SK.analysis.estimate)
  V <- z$vcov
  if (is.null(theta) || is.null(V))
    stop("The SK object does not store analysis-scale estimates and their covariance matrix.", call. = FALSE)
  groups <- sort(unique(as.integer(tab$SK.numeric.group)))
  key <- unique(tab[, c("SK.numeric.group", "Group"), drop = FALSE])
  key <- key[order(key$SK.numeric.group), , drop = FALSE]
  letter.of <- stats::setNames(as.character(key$Group), as.character(key$SK.numeric.group))
  cols <- c("group1", "group2", "label1", "label2", "n1", "n2",
            "estimate", "SE", "statistic", "p.value", "lower", "upper")
  empty <- data.frame(matrix(ncol = length(cols), nrow = 0L,
                             dimnames = list(NULL, cols)))
  empty$group1 <- integer(); empty$group2 <- integer()
  empty$label1 <- character(); empty$label2 <- character()
  empty$n1 <- integer(); empty$n2 <- integer()
  if (length(groups) < 2L) {
    return(structure(empty, class = c("SK.group.contrasts", "data.frame"),
                     level = level, scale = z$analysis.scale,
                     note = "A single Scott-Knott group was found, so there are no between-group contrasts."))
  }
  crit <- stats::qnorm(1 - (1 - level) / 2)
  k <- length(theta)
  rows <- lapply(utils::combn(groups, 2, simplify = FALSE), function(pr) {
    i1 <- which(tab$SK.numeric.group == pr[1L])
    i2 <- which(tab$SK.numeric.group == pr[2L])
    cvec <- numeric(k)
    cvec[i1] <- 1 / length(i1)
    cvec[i2] <- -1 / length(i2)
    est <- sum(cvec * theta)
    var <- drop(t(cvec) %*% V %*% cvec)
    se <- if (is.finite(var) && var > 0) sqrt(var) else NA_real_
    stat <- if (is.finite(se) && se > 0) est / se else NA_real_
    pval <- if (is.finite(stat)) 2 * stats::pnorm(-abs(stat)) else NA_real_
    data.frame(group1 = pr[1L], group2 = pr[2L],
               label1 = unname(letter.of[as.character(pr[1L])]),
               label2 = unname(letter.of[as.character(pr[2L])]),
               n1 = length(i1), n2 = length(i2),
               estimate = est, SE = se, statistic = stat, p.value = pval,
               lower = est - crit * se, upper = est + crit * se,
               stringsAsFactors = FALSE)
  })
  out <- do.call(rbind, rows)
  rownames(out) <- NULL
  structure(out, class = c("SK.group.contrasts", "data.frame"),
            level = level, scale = z$analysis.scale,
            method = paste0("linear contrast of the EMMs on the analysis scale (",
                            z$analysis.scale, "): group mean minus group mean, ",
                            "variance c'Vc from the EMM covariance matrix V; ",
                            "normal approximation"),
            note = NULL)
}

#' Contrasts between Scott-Knott groups
#'
#' For every pair of Scott-Knott groups, the difference between the
#' group means of the estimated marginal means (mean of the EMMs in one
#' group minus mean of the EMMs in the other), with its standard error
#' from the EMM covariance matrix \code{V} (\code{Var(c'theta) = c'Vc},
#' where \code{c} has \code{1/n1} on the members of the first group and
#' \code{-1/n2} on the members of the second), a normal-approximation
#' test statistic and p-value, and a confidence interval at
#' \code{level}. The contrasts are computed on the *analysis* scale
#' (the scale the partition was computed on, recorded in the
#' \code{scale} attribute); they are not back-transformed to the
#' display scale.
#'
#' There is deliberately no \dQuote{H} or \dQuote{E} statistic here:
#' Scott-Knott partitioning has no H/E analogue in this package, and
#' none is invented. The group contrasts, the covariance heatmap
#' (\code{SK_emm_cov_heatmap()}) and the split tree
#' (\code{SK_split_tree()}) are the honest counterparts: they expose
#' the same information (which groups differ, by how much, with what
#' uncertainty, and which split produced them) without pretending a
#' statistic exists that does not.
#'
#' @param x An \code{SK.generalized}, \code{SK.by}, or \code{SK.list}
#'   object.
#' @param level Confidence level for the intervals (default 0.95).
#' @return A data frame of class \code{SK.group.contrasts} with one row
#'   per unordered pair of groups and columns \code{group1},
#'   \code{group2} (numeric group codes), \code{label1},
#'   \code{label2} (group letters), \code{n1}, \code{n2} (group
#'   sizes), \code{estimate}, \code{SE}, \code{statistic},
#'   \code{p.value}, \code{lower}, \code{upper}. With a single group
#'   the result has zero rows and the reason in the \code{note}
#'   attribute. For \code{SK.by} the rows of all strata are stacked
#'   with the stratum columns first; for \code{SK.list} a named list
#'   of tables is returned. Attributes record \code{level},
#'   \code{scale} and the method.
#' @export
SK_group_contrasts <- function(x, level = 0.95) {
  if (!is.numeric(level) || length(level) != 1L || level <= 0 || level >= 1)
    stop("'level' must be between 0 and 1.", call. = FALSE)
  if (inherits(x, "SK.list"))
    return(lapply(x$analyses, SK_group_contrasts, level = level))
  if (inherits(x, "SK.by")) {
    tabs <- lapply(x$strata, function(z) {
      t <- .sk_group_contrasts_one(z, level)
      if (length(z$by) && nrow(t)) {
        byv <- z$table[1L, z$by, drop = FALSE]
        t <- cbind(byv[rep(1L, nrow(t)), , drop = FALSE], t)
        rownames(t) <- NULL
      }
      t
    })
    out <- do.call(rbind, tabs)
    rownames(out) <- NULL
    return(structure(out, class = c("SK.group.contrasts", "data.frame"),
                     level = level, scale = x$strata[[1L]]$analysis.scale,
                     method = attr(tabs[[1L]], "method"),
                     note = attr(tabs[[1L]], "note")))
  }
  .sk_group_contrasts_one(x, level)
}

