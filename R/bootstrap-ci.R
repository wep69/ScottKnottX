# Parametric bootstrap confidence intervals for estimated marginal means --------
#
# Unlike the constraint-based bootstrap used by SK(engine = "bootstrap"),
# which resamples under a node null hypothesis to calibrate split decisions,
# SK_bootstrap_ci() resamples under the *fitted* model: it simulates new
# responses from the fitted model, refits, and recomputes the EMMs. The
# result is an interval for the estimate itself, not a test.

.sk_bootstrap_ci_beta <- function(fit) {
  if (inherits(fit, c("lmerMod", "glmerMod"))) {
    if (!requireNamespace("lme4", quietly = TRUE))
      stop("Package 'lme4' is required.")
    return(as.numeric(lme4::fixef(fit)))
  }
  as.numeric(stats::coef(fit))
}

.sk_bootstrap_ci_linkinv <- function(model) {
  if (inherits(model, c("glm", "glmerMod", "negbin"))) {
    inv <- tryCatch(model$family$linkinv, error = function(e) NULL)
    if (is.function(inv)) return(inv)
  }
  function(x) x
}

#' Parametric bootstrap confidence intervals for estimated marginal means
#'
#' Simulates new responses from the fitted model (parametric bootstrap under
#' the fitted model, not under a null hypothesis), refits the model, and
#' recomputes the estimated marginal means (EMMs) in each replicate. Returns
#' one row per EMM level with a bootstrap standard error, a percentile
#' interval, a normal interval, and a BCa interval when it can be computed.
#'
#' The BCa interval needs a jackknife acceleration constant, which refits the
#' model once per observation. BCa is therefore attempted only when the
#' number of observations is at most 150 (and is skipped, with a note, when
#' the jackknife refits fail or the bias correction is undefined). Set
#' `bca = FALSE` to skip it, which is also the fast option for mixed models.
#'
#' When `averaging.scale = "model"` (the default) the EMMs are linear
#' functions of the coefficients, so each replicate is evaluated from the
#' refitted coefficients through the EMM linear-function matrix instead of
#' rebuilding the `emmeans` grid; the result is identical to rebuilding the
#' grid and is checked against it. With `averaging.scale = "response"` the
#' grid is rebuilt in every replicate, which is slower.
#'
#' For mixed models the simulation uses `stats::simulate()` defaults, i.e.
#' new random effects are drawn from their estimated distribution
#' (unconditional parametric bootstrap), which matches the population-level
#' EMM estimand.
#'
#' @param model A fitted `lm`, `glm`, `negbin`, `lmerMod`, or `glmerMod` model.
#' @param which Factor or interaction whose EMMs are intervalled.
#' @param by Optional conditioning variables.
#' @param B Number of bootstrap replicates (default 999).
#' @param level Confidence level (default 0.95).
#' @param seed Optional reproducibility seed. The user's random-number state
#'   is restored afterwards.
#' @param averaging.scale Scale on which predictions are averaged:
#'   `"model"` (default) or `"response"`.
#' @param display.scale Scale of the returned estimates: `"response"`
#'   (default) or `"model"` (`"link"` is an alias of `"model"`).
#' @param weights Marginal-averaging weights passed to `emmeans`.
#' @param at Reference-grid `at` specifications passed to `emmeans`.
#' @param emm.args Additional arguments passed to `emmeans`.
#' @param component,what Passed to `emmeans` for models that use them.
#' @param bca Logical; compute the BCa interval when feasible (default
#'   `TRUE`). See Details.
#' @return An object of class `SK.bootstrap.ci` (a data frame) with one row
#'   per EMM level and columns `level`, `estimate`, `boot.SE`,
#'   `lower.percentile`, `upper.percentile`, `lower.bca`, `upper.bca`,
#'   `lower.normal`, `upper.normal`, and `B.used`. Attributes record `B`,
#'   `B.failed`, `level`, `seed`, the method, the scales, and the bootstrap
#'   draws (`boot.draws`, levels by successful replicates).
#' @export
SK_bootstrap_ci <- function(model, which, by = NULL, B = 999, level = 0.95,
                            seed = NULL,
                            averaging.scale = c("model", "response"),
                            display.scale = c("response", "model", "link"),
                            weights = "equal", at = NULL, emm.args = list(),
                            component = NULL, what = NULL, bca = TRUE) {
  if (!inherits(model, c("lm", "glm", "negbin", "lmerMod", "glmerMod")))
    stop("SK_bootstrap_ci() currently supports lm/glm/negbin/lmerMod/glmerMod models, ",
         "not class '", paste(class(model), collapse = "/"), "'.", call. = FALSE)
  if (!is.character(which) || length(which) != 1L)
    stop("'which' must be one character string.", call. = FALSE)
  if (!is.null(by) && !is.character(by))
    stop("'by' must be NULL or a character vector.", call. = FALSE)
  B <- as.integer(B)[1L]
  if (!is.finite(B) || B < 1L) stop("'B' must be a positive integer.", call. = FALSE)
  if (!is.numeric(level) || length(level) != 1L || level <= 0 || level >= 1)
    stop("'level' must be between 0 and 1.", call. = FALSE)
  averaging.scale <- match.arg(averaging.scale)
  display.scale <- .sk_scale(display.scale[1L])

  emm <- tryCatch(.sk_emmeans_base(model, which = which, by = by,
                                   component = component, what = what, at = at,
                                   weights = weights, emm.args = emm.args,
                                   averaging.scale = averaging.scale),
                  error = function(e) stop("Unable to construct the requested EMM grid: ",
                                           conditionMessage(e), call. = FALSE))
  which.vars <- .sk_label_vars(which)
  id.vars <- unique(c(which.vars, by))
  dsum <- as.data.frame(summary(emm, infer = c(FALSE, FALSE)))
  labels <- .sk_make_labels(dsum, id.vars[id.vars %in% names(dsum)])
  if (anyNA(labels) || !length(labels))
    stop("Unable to label the EMM grid.", call. = FALSE)
  dtype <- if (display.scale == "response") "response" else "link"
  dsum <- as.data.frame(summary(emm, infer = c(FALSE, FALSE), type = dtype))
  ec <- .sk_estimate_column(dsum)
  theta_hat <- as.numeric(dsum[[ec]])
  if (any(!is.finite(theta_hat)))
    stop("Non-finite EMMs are not supported.", call. = FALSE)
  # Model-scale point estimates (fast path works on the model scale; only
  # needed when averaging.scale == "model", which is also the fast path).
  theta_hat_model <- if (averaging.scale == "model") {
    msum <- as.data.frame(summary(emm, infer = c(FALSE, FALSE), type = "link"))
    mc <- .sk_estimate_column(msum)
    as.numeric(msum[[mc]])
  } else {
    theta_hat
  }

  form <- tryCatch(stats::formula(model), error = function(e) NULL)
  if (is.null(form) || !is.symbol(form[[2L]]))
    stop("SK_bootstrap_ci() requires a simple univariate response in the model formula.",
         call. = FALSE)
  response <- as.character(form[[2L]])
  dat <- tryCatch(stats::model.frame(model), error = function(e) NULL)
  if (is.null(dat) || !response %in% names(dat))
    stop("Could not reconstruct the model frame for parametric bootstrap.", call. = FALSE)
  n.obs <- nrow(dat)
  linkinv <- .sk_bootstrap_ci_linkinv(model)
  to_display <- function(th_model) {
    if (display.scale == "response") linkinv(th_model) else th_model
  }

  # Fast path: EMMs as linear functions of the coefficients on the model
  # scale. Accept it only if it reproduces the emmeans point estimates;
  # otherwise fall back to rebuilding the grid in every replicate.
  L <- tryCatch(methods::slot(emm, "linfct"), error = function(e) NULL)
  beta0 <- .sk_bootstrap_ci_beta(model)
  fast <- averaging.scale == "model" && !is.null(L) && is.matrix(L) &&
    ncol(L) == length(beta0) && nrow(L) == length(theta_hat) &&
    isTRUE(all.equal(unname(as.numeric(L %*% beta0)), unname(theta_hat_model),
                     tolerance = 1e-6)) &&
    isTRUE(all.equal(unname(to_display(as.numeric(L %*% beta0))),
                     unname(theta_hat), tolerance = 1e-6))
  emm_theta <- function(fitb) {
    if (fast) {
      return(to_display(as.numeric(L %*% .sk_bootstrap_ci_beta(fitb))))
    }
    eb <- tryCatch(.sk_emmeans_base(fitb, which = which, by = by,
                                    component = component, what = what, at = at,
                                    weights = weights, emm.args = emm.args,
                                    averaging.scale = averaging.scale),
                   error = function(e) NULL)
    if (is.null(eb)) return(rep(NA_real_, length(theta_hat)))
    sb <- tryCatch(as.data.frame(summary(eb, infer = c(FALSE, FALSE), type = dtype)),
                   error = function(e) NULL)
    if (is.null(sb)) return(rep(NA_real_, length(theta_hat)))
    labs <- .sk_make_labels(sb, id.vars[id.vars %in% names(sb)])
    ii <- match(labels, labs)
    if (anyNA(ii)) return(rep(NA_real_, length(theta_hat)))
    as.numeric(sb[[.sk_estimate_column(sb)]][ii])
  }

  res <- .sk_with_seed(seed, {
    sim <- tryCatch(stats::simulate(model, nsim = B),
                    error = function(e) stop("Parametric simulation from the fitted model failed: ",
                                             conditionMessage(e), call. = FALSE))
    sim <- as.data.frame(sim)
    if (ncol(sim) != B)
      stop("Parametric simulation did not return one column per replicate.", call. = FALSE)
    draws <- matrix(NA_real_, nrow = length(theta_hat), ncol = B)
    n.failed <- 0L
    for (b in seq_len(B)) {
      db <- dat
      db[[response]] <- sim[[b]]
      fitb <- tryCatch(suppressWarnings(stats::update(model, data = db)),
                       error = function(e) NULL)
      if (is.null(fitb)) { n.failed <- n.failed + 1L; next }
      thb <- tryCatch(emm_theta(fitb), error = function(e) rep(NA_real_, length(theta_hat)))
      if (all(is.finite(thb))) draws[, b] <- thb else n.failed <- n.failed + 1L
    }
    keep <- stats::complete.cases(t(draws))
    list(draws = draws[, keep, drop = FALSE], n.failed = n.failed + sum(!keep))
  })
  draws <- res$draws
  n.failed <- res$n.failed
  B.used <- ncol(draws)
  if (B.used < 2L)
    stop("Too few successful bootstrap replicates (", B.used, " of ", B, "). ",
         "Check the model fit; refits failed or produced non-finite EMMs.", call. = FALSE)

  alpha <- 1 - level
  zcrit <- stats::qnorm(1 - alpha / 2)
  boot.se <- apply(draws, 1, stats::sd)
  ci.p <- t(apply(draws, 1, stats::quantile,
                  probs = c(alpha / 2, 1 - alpha / 2), names = FALSE, type = 7))
  ci.n <- cbind(theta_hat - zcrit * boot.se, theta_hat + zcrit * boot.se)

  # BCa interval via a leave-one-observation-out jackknife for acceleration.
  bca.note <- NULL
  ci.bca <- matrix(NA_real_, nrow = length(theta_hat), ncol = 2)
  if (isTRUE(bca)) {
    if (B.used < 99L) {
      bca.note <- paste0("BCa skipped: only ", B.used, " successful replicates (< 99).")
    } else if (n.obs > 150L) {
      bca.note <- paste0("BCa skipped: jackknife needs one refit per observation and n = ",
                         n.obs, " exceeds the cap of 150; use bca = FALSE or a smaller data set.")
    } else {
      jack <- matrix(NA_real_, nrow = length(theta_hat), ncol = n.obs)
      for (i in seq_len(n.obs)) {
        db <- dat[-i, , drop = FALSE]
        fitj <- tryCatch(suppressWarnings(stats::update(model, data = db)),
                         error = function(e) NULL)
        if (is.null(fitj)) next
        thj <- tryCatch(emm_theta(fitj), error = function(e) rep(NA_real_, length(theta_hat)))
        if (all(is.finite(thj))) jack[, i] <- thj
      }
      jack.ok <- stats::complete.cases(t(jack))
      if (sum(!jack.ok) > 0.25 * n.obs) {
        bca.note <- paste0("BCa unavailable: ", sum(!jack.ok), " of ", n.obs,
                           " jackknife refits failed.")
      } else {
        jack <- jack[, jack.ok, drop = FALSE]
        jm <- rowMeans(jack)
        num <- rowSums((jm - jack)^3)
        den <- 6 * (rowSums((jm - jack)^2))^1.5
        acc <- ifelse(den > 0, num / den, NA_real_)
        p.less <- rowMeans(draws < theta_hat)
        z0 <- stats::qnorm(p.less)
        ok.bca <- is.finite(z0) & is.finite(acc)
        if (!all(ok.bca)) {
          bca.note <- paste0("BCa unavailable for ",
                             paste(labels[!ok.bca], collapse = ", "),
                             ": bias correction or acceleration is not finite ",
                             "(all bootstrap replicates on one side of the estimate, ",
                             "or a degenerate jackknife).")
        }
        for (k in which(ok.bca)) {
          a1 <- stats::pnorm(z0[k] + (z0[k] + stats::qnorm(alpha / 2)) /
                               (1 - acc[k] * (z0[k] + stats::qnorm(alpha / 2))))
          a2 <- stats::pnorm(z0[k] + (z0[k] + stats::qnorm(1 - alpha / 2)) /
                               (1 - acc[k] * (z0[k] + stats::qnorm(1 - alpha / 2))))
          if (is.finite(a1) && is.finite(a2) && a1 > 0 && a2 < 1 && a1 < a2) {
            ci.bca[k, ] <- stats::quantile(draws[k, ], probs = c(a1, a2),
                                           names = FALSE, type = 7)
          } else {
            bca.note <- paste0("BCa unavailable for ", labels[k],
                               ": adjusted tail probabilities outside (0, 1).")
          }
        }
      }
    }
  } else {
    bca.note <- "BCa not requested (bca = FALSE)."
  }

  out <- data.frame(
    level = labels, estimate = theta_hat, boot.SE = boot.se,
    lower.percentile = ci.p[, 1], upper.percentile = ci.p[, 2],
    lower.bca = ci.bca[, 1], upper.bca = ci.bca[, 2],
    lower.normal = ci.n[, 1], upper.normal = ci.n[, 2],
    B.used = B.used, stringsAsFactors = FALSE
  )
  structure(out, class = c("SK.bootstrap.ci", "data.frame"),
            B = B, B.used = B.used, B.failed = n.failed,
            level = level, seed = seed,
            method = "parametric bootstrap under the fitted model",
            averaging.scale = averaging.scale,
            display.scale = display.scale,
            model.class = class(model)[1L],
            fast.path = fast, bca.note = bca.note,
            boot.draws = draws)
}

#' @export
print.SK.bootstrap.ci <- function(x, digits = 4L, ...) {
  cat("Parametric bootstrap CIs for EMMs\n")
  cat("Model class:", attr(x, "model.class"),
      " | averaging:", attr(x, "averaging.scale"),
      " | display:", attr(x, "display.scale"),
      " | level:", attr(x, "level"), "\n")
  cat("Method:", attr(x, "method"), "\n")
  cat("B used:", attr(x, "B.used"), "of", attr(x, "B"),
      "requested (", attr(x, "B.failed"), " failed)",
      if (!is.null(attr(x, "seed"))) paste0("; seed: ", attr(x, "seed")) else "",
      "\n\n", sep = "")
  cols <- intersect(c("level", "estimate", "boot.SE",
                      "lower.percentile", "upper.percentile",
                      "lower.bca", "upper.bca",
                      "lower.normal", "upper.normal"),
                    names(x))
  print(as.data.frame(x)[, cols, drop = FALSE],
        digits = digits, row.names = FALSE, ...)
  if (!is.null(attr(x, "bca.note"))) cat("\nBCa:", attr(x, "bca.note"), "\n")
  invisible(x)
}

# Consolidated tables and partition stability (Phase 6C) ----------------------
#
# A consolidated table puts the two interval systems the package already
# produces side by side: the mvnorm/emmeans interval stored in SK_table()
# and the parametric bootstrap interval from SK_bootstrap_ci(). Partition
# stability re-partitions bootstrap draws of the EMMs and records how
# often each pair of levels ends up in the same group.

.sk_boot_supported <- function(model) {
  inherits(model, c("lm", "glm", "negbin", "lmerMod", "glmerMod"))
}

.sk_consolidated_labels <- function(tab, which.vars, by.vars) {
  vars <- unique(c(which.vars, by.vars))
  vars <- vars[vars %in% names(tab)]
  if (!length(vars)) return(rownames(tab))
  .sk_make_labels(tab, vars)
}

.sk_consolidated_boot <- function(model, which, by, B, level, seed,
                                  averaging.scale, display.scale, bca) {
  if (!.sk_boot_supported(model))
    return(paste0("Bootstrap CIs are not available for model class '",
                  paste(class(model), collapse = "/"),
                  "' (SK_bootstrap_ci() supports lm/glm/negbin/lmerMod/glmerMod); ",
                  "only the mvnorm (emmeans) intervals are shown."))
  boot <- tryCatch(
    SK_bootstrap_ci(model, which = which, by = by, B = B, level = level,
                    seed = seed, averaging.scale = averaging.scale,
                    display.scale = display.scale, bca = bca),
    error = function(e) e)
  if (inherits(boot, "error"))
    return(paste0("Bootstrap CIs unavailable: ", conditionMessage(boot)))
  boot
}

.sk_consolidated_one <- function(z, B, level, seed, ci.type, bca, boot = NULL) {
  if (!inherits(z, "SK.generalized"))
    stop("SK_consolidated_table() needs an 'SK.generalized' object ",
         "(or 'SK.by'/'SK.list').", call. = FALSE)
  tab <- z$table
  est.col <- .sk_estimate_column(tab)
  est <- as.numeric(tab[[est.col]])
  se <- as.numeric(tab$SE)
  which.vars <- .sk_label_vars(z$which)
  by.vars <- if (is.null(z$by)) character() else z$by
  id.vars <- unique(c(which.vars, by.vars))
  id.vars <- id.vars[id.vars %in% names(tab)]
  labels <- .sk_consolidated_labels(tab, which.vars, by.vars)
  sig.level <- z$out$Sig.level
  ci.cols <- .sk_ci_columns(tab)
  if (!is.null(ci.cols$lower) && !is.null(ci.cols$upper) &&
      isTRUE(abs(level - (1 - sig.level)) < 1e-8)) {
    lower.mv <- as.numeric(tab[[ci.cols$lower]])
    upper.mv <- as.numeric(tab[[ci.cols$upper]])
    mv.level <- 1 - sig.level
  } else {
    df <- if (!is.null(tab$df)) suppressWarnings(as.numeric(tab$df)) else rep(Inf, nrow(tab))
    df[!is.finite(df) | df <= 0] <- Inf
    crit <- stats::qt(1 - (1 - level) / 2, df)
    lower.mv <- est - crit * se
    upper.mv <- est + crit * se
    mv.level <- level
  }
  if (is.null(boot))
    boot <- .sk_consolidated_boot(z$model, z$which, z$by, B, level, seed,
                                  z$averaging.scale, z$display.scale, bca)
  boot.note <- NULL
  bca.note <- NULL
  B.used <- NA_integer_
  lower.boot <- upper.boot <- boot.se <- rep(NA_real_, nrow(tab))
  if (is.character(boot)) {
    boot.note <- boot
  } else {
    ii <- match(labels, boot$level)
    if (anyNA(ii))
      stop("Bootstrap CI levels do not match the SK table levels.", call. = FALSE)
    B.used <- as.integer(attr(boot, "B.used"))
    boot.se <- as.numeric(boot$boot.SE[ii])
    lo.col <- switch(ci.type, percentile = "lower.percentile",
                     normal = "lower.normal", bca = "lower.bca")
    hi.col <- switch(ci.type, percentile = "upper.percentile",
                     normal = "upper.normal", bca = "upper.bca")
    lower.boot <- as.numeric(boot[[lo.col]][ii])
    upper.boot <- as.numeric(boot[[hi.col]][ii])
    bca.note <- attr(boot, "bca.note")
    if (any(!is.finite(lower.boot)) || any(!is.finite(upper.boot)))
      bca.note <- paste0("Some bootstrap ", ci.type, " intervals are not finite; ",
                         "those cells are NA. ",
                         if (!is.null(bca.note)) bca.note else "")
  }
  out <- data.frame(tab[, id.vars, drop = FALSE],
                    estimate = est, SE = se,
                    lower.mvnorm = lower.mv, upper.mvnorm = upper.mv,
                    lower.boot = lower.boot, upper.boot = upper.boot,
                    boot.SE = boot.se, group = as.character(tab$Group),
                    B.used = B.used, stringsAsFactors = FALSE,
                    check.names = FALSE)
  structure(out, class = c("SK.consolidated", "data.frame"),
            level = level, mvnorm.level = mv.level, B = B, B.used = B.used,
            ci.type = ci.type, bca = bca, seed = seed,
            boot.note = boot.note, bca.note = bca.note,
            model.class = class(z$model)[1L],
            which.vars = which.vars, by.vars = by.vars,
            averaging.scale = z$averaging.scale,
            inference.scale = z$inference.scale,
            display.scale = z$display.scale,
            engine = z$engine, sig.level = sig.level)
}

#' Consolidated table: mvnorm and bootstrap intervals side by side
#'
#' Builds one table per analysis from an \code{SK.generalized} object
#' (one table per stratum for \code{SK.by}, one per analysis for
#' \code{SK.list}) with, for every level, the estimate and standard error
#' from \code{SK_table()}, the mvnorm/emmeans interval, the parametric
#' bootstrap interval from \code{SK_bootstrap_ci()} (same model, scales
#' and level), the Scott-Knott group letter, and \code{B.used}.
#'
#' The mvnorm interval is taken from the \code{SK} table itself when the
#' requested \code{level} matches the level used by the \code{SK()} call
#' (so it is identical to \code{SK_table()} by construction); otherwise
#' it is recomputed as estimate +/- the t (or normal, when no finite
#' degrees of freedom are stored) critical value times the standard
#' error. The bootstrap interval is computed on the display scale of the
#' \code{SK} object.
#'
#' Bootstrap intervals need \code{SK_bootstrap_ci()}, which supports
#' \code{lm}/\code{glm}/\code{negbin}/\code{lmerMod}/\code{glmerMod}
#' models. For other model classes the bootstrap columns are \code{NA},
#' a warning is issued, and the reason is recorded in the
#' \code{boot.note} attribute; the mvnorm columns are still returned.
#' Legacy \code{SK} objects are not supported: they store neither the
#' fitted model nor the covariance matrix, so neither interval system
#' can be rebuilt from them (re-run \code{SK()} on the model object).
#'
#' @param x An \code{SK.generalized}, \code{SK.by}, or \code{SK.list}
#'   object.
#' @param B Number of bootstrap replicates passed to
#'   \code{SK_bootstrap_ci()} (default 999).
#' @param level Confidence level for both interval systems (default
#'   0.95).
#' @param seed Optional reproducibility seed, passed to
#'   \code{SK_bootstrap_ci()}. The user's random-number state is
#'   restored afterwards.
#' @param ci.type Which bootstrap interval to report: \code{"percentile"}
#'   (default), \code{"normal"}, or \code{"bca"}.
#' @param bca Logical; compute the BCa interval when feasible (passed to
#'   \code{SK_bootstrap_ci()}; only used when \code{ci.type = "bca"}).
#' @return A data frame of class \code{SK.consolidated} (a named list of
#'   them for \code{SK.list}) with the identifying columns of the
#'   \code{SK} table and \code{estimate}, \code{SE},
#'   \code{lower.mvnorm}, \code{upper.mvnorm}, \code{lower.boot},
#'   \code{upper.boot}, \code{boot.SE}, \code{group} (Scott-Knott
#'   letter) and \code{B.used}. Attributes record \code{level},
#'   \code{mvnorm.level}, \code{B}, \code{B.used}, \code{ci.type},
#'   \code{seed}, the scales, the engine, and \code{boot.note} /
#'   \code{bca.note} when applicable.
#' @export
SK_consolidated_table <- function(x, B = 999, level = 0.95, seed = NULL,
                                  ci.type = c("percentile", "normal", "bca"),
                                  bca = TRUE) {
  ci.type <- match.arg(ci.type)
  B <- as.integer(B)[1L]
  if (!is.finite(B) || B < 1L) stop("'B' must be a positive integer.", call. = FALSE)
  if (!is.numeric(level) || length(level) != 1L || level <= 0 || level >= 1)
    stop("'level' must be between 0 and 1.", call. = FALSE)
  if (inherits(x, "SK.list"))
    return(lapply(x$analyses, SK_consolidated_table, B = B, level = level,
                  seed = seed, ci.type = ci.type, bca = bca))
  if (inherits(x, "SK.by")) {
    z1 <- x$strata[[1L]]
    boot <- .sk_consolidated_boot(z1$model, z1$which, x$by, B, level, seed,
                                  z1$averaging.scale, z1$display.scale, bca)
    tabs <- lapply(x$strata, function(z)
      .sk_consolidated_one(z, B, level, seed, ci.type, bca, boot = boot))
    out <- do.call(rbind, tabs)
    rownames(out) <- NULL
    note <- if (is.character(boot)) boot else NULL
    if (!is.null(note)) warning(note, call. = FALSE)
    return(structure(out, class = c("SK.consolidated", "data.frame"),
                     level = level, B = B, ci.type = ci.type, bca = bca,
                     seed = seed, boot.note = note,
                     bca.note = if (!is.character(boot)) attr(boot, "bca.note") else NULL,
                     model.class = class(z1$model)[1L],
                     which.vars = .sk_label_vars(z1$which), by.vars = x$by,
                     averaging.scale = z1$averaging.scale,
                     inference.scale = z1$inference.scale,
                     display.scale = z1$display.scale,
                     engine = z1$engine, sig.level = z1$out$Sig.level))
  }
  out <- .sk_consolidated_one(x, B, level, seed, ci.type, bca, boot = NULL)
  if (!is.null(attr(out, "boot.note"))) warning(attr(out, "boot.note"), call. = FALSE)
  out
}

.sk_stability_boot <- function(z, B, seed) {
  if (!.sk_boot_supported(z$model))
    stop("Partition stability needs parametric bootstrap draws ",
         "(SK_bootstrap_ci), which supports lm/glm/negbin/lmerMod/glmerMod ",
         "models, not class '", paste(class(z$model), collapse = "/"), "'.",
         call. = FALSE)
  SK_bootstrap_ci(z$model, which = z$which, by = z$by, B = B, level = 0.95,
                  seed = seed, averaging.scale = z$averaging.scale,
                  display.scale = z$analysis.scale, bca = FALSE)
}

.sk_stability_one <- function(z, B, seed, mc.B, split.criterion, boot = NULL) {
  if (!inherits(z, "SK.generalized"))
    stop("SK_partition_stability() needs an 'SK.generalized' object ",
         "(or 'SK.by'/'SK.list').", call. = FALSE)
  tab <- z$table
  theta <- as.numeric(tab$SK.analysis.estimate)
  V <- z$vcov
  if (is.null(theta) || is.null(V))
    stop("The SK object does not store analysis-scale estimates and their covariance matrix.", call. = FALSE)
  which.vars <- .sk_label_vars(z$which)
  by.vars <- if (is.null(z$by)) character() else z$by
  labels <- .sk_make_labels(tab, which.vars)
  k <- length(labels)
  if (k < 2L) stop("Partition stability needs at least two levels.", call. = FALSE)
  if (is.null(boot)) boot <- .sk_stability_boot(z, B, seed)
  draws <- attr(boot, "boot.draws")
  full <- .sk_consolidated_labels(tab, which.vars, by.vars)
  ii <- match(full, boot$level)
  if (anyNA(ii) || is.null(draws))
    stop("Bootstrap draws do not match the SK table levels.", call. = FALSE)
  draws <- draws[ii, , drop = FALSE]
  B.used <- ncol(draws)
  obs.groups <- as.integer(tab$SK.numeric.group)
  alpha.eff <- z$out$Effective.alpha
  parts <- vector("list", B.used)
  for (b in seq_len(B.used)) {
    th <- draws[, b]
    ord <- order(th, decreasing = TRUE)
    part <- .sk_with_seed(if (is.null(seed)) NULL else seed + b - 1L, {
      .sk_partition_generalized(th[ord], V[ord, ord, drop = FALSE], labels[ord],
                                sig.level = alpha.eff, engine = "mvnorm", B = mc.B,
                                split.criterion = split.criterion,
                                criterion = z$criterion, min.effect = z$min.effect,
                                effect.scale = z$effect.scale,
                                alpha.method = z$alpha.method)
    })
    g <- integer(k)
    g[ord] <- part$group
    parts[[b]] <- g
  }
  same <- matrix(0, k, k)
  for (g in parts) same <- same + outer(g, g, "==")
  prop <- same / B.used
  diag(prop) <- 1
  dimnames(prop) <- list(labels, labels)
  obs.same <- outer(obs.groups, obs.groups, "==")
  exact <- mean(vapply(parts, function(g) all(outer(g, g, "==") == obs.same), logical(1)))
  ij <- utils::combn(k, 2)
  out <- data.frame(level1 = labels[ij[1L, ]], level2 = labels[ij[2L, ]],
                    same.group.observed = obs.same[cbind(ij[1L, ], ij[2L, ])],
                    stability = prop[cbind(ij[1L, ], ij[2L, ])],
                    B.used = B.used, stringsAsFactors = FALSE)
  structure(out, class = c("SK.partition.stability", "data.frame"),
            labels = labels, matrix = prop, B = B, B.used = B.used,
            B.failed = attr(boot, "B.failed"), seed = seed, mc.B = mc.B,
            split.criterion = split.criterion, exact.match = exact,
            partitions = parts, observed.groups = obs.groups,
            method = paste0("parametric bootstrap of the EMMs under the fitted model ",
                            "(SK_bootstrap_ci draws on the analysis scale); each replicate ",
                            "re-partitioned with engine='mvnorm' at the effective alpha of ",
                            "the original analysis"))
}

#' Partition stability under parametric bootstrap
#'
#' Re-partitions bootstrap draws of the estimated marginal means and
#' records, for every pair of levels, the proportion of replicates in
#' which the pair falls in the same Scott-Knott group. A pair that is
#' together in the observed partition but rarely together under
#' bootstrap has an unstable split; a pair that is apart in the observed
#' partition but often together under bootstrap is a split the data
#' barely support.
#'
#' The draws come from \code{SK_bootstrap_ci()} on the *analysis* scale
#' (the scale the partition was computed on), i.e. a parametric
#' bootstrap under the fitted model, not under a node null. Each
#' replicate is re-partitioned with \code{engine = "mvnorm"} at the
#' effective alpha of the original analysis, with the same criterion,
#' minimum effect and alpha method; the inner Monte Carlo calibration
#' of each replicate uses a fixed \code{mc.B} draws. With \code{seed}
#' set, the result is fully reproducible: the bootstrap draws use
#' \code{seed}, and replicate \code{b} calibrates its splits under
#' \code{seed + b - 1}.
#'
#' @param x An \code{SK.generalized}, \code{SK.by}, or \code{SK.list}
#'   object. The model must be supported by \code{SK_bootstrap_ci()}
#'   (lm/glm/negbin/lmerMod/glmerMod); other classes stop with a clear
#'   message.
#' @param B Number of bootstrap replicates for the EMM draws (default
#'   199).
#' @param seed Optional reproducibility seed (see Details).
#' @param mc.B Fixed number of Monte Carlo draws used to calibrate each
#'   split inside each bootstrap replicate (default 99). Larger values
#'   sharpen the replicate p-values at linear cost in run time.
#' @param split.criterion Split statistic used inside each replicate:
#'   \code{"wald"} (default) or \code{"between"}. Use the same value
#'   as in the original \code{SK()} call (the default in both).
#' @return A data frame of class \code{SK.partition.stability} with one
#'   row per unordered pair of levels and columns \code{level1},
#'   \code{level2}, \code{same.group.observed} (whether the pair shares
#'   a group in the observed partition), \code{stability} (proportion
#'   of replicates with the pair in the same group) and \code{B.used}.
#'   Attributes carry the full \code{matrix} of pairwise proportions
#'   (diagonal 1), \code{B}, \code{B.used}, \code{B.failed},
#'   \code{seed}, \code{mc.B}, \code{exact.match} (proportion of
#'   replicates reproducing the observed partition exactly),
#'   \code{partitions} (the per-replicate group vectors, in label
#'   order) and the method note. For \code{SK.by} the rows of all
#'   strata are stacked with the stratum columns first and
#'   \code{matrix} / \code{exact.match} become named lists per stratum.
#' @export
SK_partition_stability <- function(x, B = 199, seed = NULL, mc.B = 99,
                                   split.criterion = c("wald", "between")) {
  split.criterion <- match.arg(split.criterion)
  B <- as.integer(B)[1L]
  mc.B <- as.integer(mc.B)[1L]
  if (!is.finite(B) || B < 1L) stop("'B' must be a positive integer.", call. = FALSE)
  if (!is.finite(mc.B) || mc.B < 1L) stop("'mc.B' must be a positive integer.", call. = FALSE)
  if (inherits(x, "SK.list"))
    return(lapply(x$analyses, SK_partition_stability, B = B, seed = seed,
                  mc.B = mc.B, split.criterion = split.criterion))
  if (inherits(x, "SK.by")) {
    z1 <- x$strata[[1L]]
    boot <- .sk_stability_boot(z1, B, seed)
    ones <- lapply(x$strata, function(z)
      .sk_stability_one(z, B, seed, mc.B, split.criterion, boot = boot))
    tabs <- lapply(seq_along(ones), function(s) {
      z <- x$strata[[s]]
      t <- ones[[s]]
      if (length(z$by)) {
        byv <- z$table[1L, z$by, drop = FALSE]
        t <- cbind(byv[rep(1L, nrow(t)), , drop = FALSE], t)
        rownames(t) <- NULL
      }
      t
    })
    out <- do.call(rbind, tabs)
    rownames(out) <- NULL
    return(structure(out, class = c("SK.partition.stability", "data.frame"),
                     B = B, B.used = attr(boot, "B.used"),
                     B.failed = attr(boot, "B.failed"), seed = seed, mc.B = mc.B,
                     split.criterion = split.criterion,
                     matrix = lapply(ones, function(z) attr(z, "matrix")),
                     exact.match = vapply(ones, function(z) attr(z, "exact.match"), numeric(1)),
                     method = attr(ones[[1L]], "method")))
  }
  .sk_stability_one(x, B, seed, mc.B, split.criterion, boot = NULL)
}
