# Model pre-flight diagnostics --------------------------------------------------

.sk_issue <- function(severity = c("info", "warning", "error"), code, message) {
  severity <- match.arg(severity)
  data.frame(severity = severity, code = code, message = message,
             stringsAsFactors = FALSE)
}

.sk_bind_issues <- function(x) {
  x <- Filter(Negate(is.null), x)
  if (!length(x)) return(data.frame(severity = character(), code = character(),
                                    message = character(), stringsAsFactors = FALSE))
  do.call(rbind, x)
}

.sk_cluster_counts <- function(model) {
  if (!inherits(model, c("lmerMod", "glmerMod")) || !requireNamespace("lme4", quietly = TRUE))
    return(integer())
  out <- tryCatch(lme4::ngrps(model), error = function(e) integer())
  if (!length(out)) return(integer())
  setNames(as.integer(out), names(out))
}

#' Pre-flight diagnostics before Scott-KnottX partitioning
#'
#' Examines model-level conditions that can make post-model grouping misleading,
#' including convergence, singularity, boundary fits, extreme GLM coefficients,
#' mixed-model cluster counts, non-positive Hessians in glmmTMB, and GAMLSS
#' convergence. Optional simulation-based residual diagnostics are deliberately
#' opt-in because they may be computationally expensive.
#'
#' @param model A fitted model supported by ScottKnottX.
#' @param simulate Logical; if TRUE and DHARMa is installed, run a compact
#'   simulation-based residual diagnostic for GLMM-like models.
#' @param nsim Number of DHARMa simulations when `simulate = TRUE`.
#' @param min.clusters Cluster-count threshold below which mixed-model inference
#'   is flagged for special care.
#' @param separation.coef Absolute GLM coefficient threshold used as a simple
#'   separation/instability warning, not as a formal separation test.
#' @param ... Reserved for future extensions.
#' @return An object of class `SK.preflight`.
#' @export
SK_preflight <- function(model, simulate = FALSE, nsim = 250L,
                         min.clusters = 10L, separation.coef = 20, ...) {
  issues <- list()
  details <- list(class = class(model))

  cf <- tryCatch(stats::coef(model), error = function(e) NULL)
  if (is.numeric(cf) && any(!is.finite(cf)))
    issues[[length(issues) + 1L]] <- .sk_issue("error", "nonfinite_coef",
                                               "One or more fitted coefficients are non-finite.")

  if (inherits(model, "glm") && !inherits(model, c("geeglm", "gam"))) {
    details$converged <- isTRUE(model$converged)
    details$boundary <- isTRUE(model$boundary)
    if (!isTRUE(model$converged))
      issues[[length(issues) + 1L]] <- .sk_issue("error", "glm_not_converged",
                                                 "The GLM did not converge.")
    if (isTRUE(model$boundary))
      issues[[length(issues) + 1L]] <- .sk_issue("warning", "glm_boundary",
                                                 "The GLM fit is on or near a boundary.")
    cfb <- tryCatch(stats::coef(model), error = function(e) numeric())
    if (length(cfb) && any(abs(cfb[is.finite(cfb)]) > separation.coef))
      issues[[length(issues) + 1L]] <- .sk_issue(
        "warning", "extreme_glm_coef",
        "At least one GLM coefficient is extremely large; inspect separation, sparse cells, and estimability."
      )
    if (identical(model$family$family, "binomial")) {
      pr <- tryCatch(stats::fitted(model), error = function(e) numeric())
      if (length(pr) && any(pr < 1e-7 | pr > 1 - 1e-7))
        issues[[length(issues) + 1L]] <- .sk_issue(
          "warning", "extreme_binomial_probability",
          "Fitted binomial probabilities are extremely close to 0 or 1; inspect separation and sparse combinations."
        )
    }
    if (model$family$family %in% c("poisson", "binomial")) {
      rp <- tryCatch(stats::residuals(model, type = "pearson"), error = function(e) numeric())
      dfr <- tryCatch(stats::df.residual(model), error = function(e) NA_real_)
      phi <- if (length(rp) && is.finite(dfr) && dfr > 0) sum(rp^2, na.rm = TRUE) / dfr else NA_real_
      details$pearson.dispersion <- phi
      if (is.finite(phi) && phi > 1.5)
        issues[[length(issues) + 1L]] <- .sk_issue(
          "warning", "glm_overdispersion",
          paste0("Pearson dispersion is ", format(round(phi, 2), nsmall = 2),
                 "; inspect overdispersion and consider a more appropriate variance model.")
        )
    }
  }

  if (inherits(model, c("lmerMod", "glmerMod"))) {
    singular <- if (requireNamespace("lme4", quietly = TRUE))
      tryCatch(lme4::isSingular(model, tol = 1e-4), error = function(e) NA) else NA
    details$singular <- singular
    if (isTRUE(singular))
      issues[[length(issues) + 1L]] <- .sk_issue(
        "warning", "singular_mixed_model",
        "The mixed model is singular; random-effect structure and resulting uncertainty should be reviewed before grouping."
      )
    msgs <- tryCatch(model@optinfo$conv$lme4$messages, error = function(e) NULL)
    if (length(msgs))
      issues[[length(issues) + 1L]] <- .sk_issue(
        "warning", "mixed_convergence_message", paste(msgs, collapse = " | ")
      )
    ng <- .sk_cluster_counts(model)
    details$clusters <- ng
    details$minimum.clusters <- if (length(ng)) min(ng) else NA_integer_
    if (length(ng) && any(ng < min.clusters))
      issues[[length(issues) + 1L]] <- .sk_issue(
        "warning", "few_clusters",
        paste0("At least one random-effect grouping factor has fewer than ", min.clusters,
               " levels. Prefer small-sample methods for Gaussian LMMs and consider parametric bootstrap/sensitivity analysis for GLMMs.")
      )
  }

  if (inherits(model, "glmmTMB")) {
    pdh <- tryCatch(isTRUE(model$sdr$pdHess), error = function(e) NA)
    conv <- tryCatch(model$fit$convergence, error = function(e) NA_integer_)
    details$pdHess <- pdh
    details$convergence.code <- conv
    if (isFALSE(pdh))
      issues[[length(issues) + 1L]] <- .sk_issue(
        "error", "glmmTMB_nonpositive_hessian",
        "glmmTMB reports a non-positive-definite Hessian; post-model grouping is not recommended until the fit is resolved."
      )
    if (is.finite(conv) && conv != 0L)
      issues[[length(issues) + 1L]] <- .sk_issue(
        "warning", "glmmTMB_convergence_code",
        paste0("glmmTMB optimizer convergence code is ", conv, ".")
      )
  }

  if (inherits(model, "gamlss")) {
    conv <- tryCatch(isTRUE(model$converged), error = function(e) NA)
    details$converged <- conv
    details$iterations <- tryCatch(model$iter, error = function(e) NA_integer_)
    if (isFALSE(conv))
      issues[[length(issues) + 1L]] <- .sk_issue(
        "error", "gamlss_not_converged",
        "The GAMLSS model did not converge; resolve convergence before interpreting groups."
      )
    qr <- tryCatch(stats::residuals(model), error = function(e) numeric())
    if (length(qr)) {
      details$quantile.residual.summary <- summary(qr)
      if (any(!is.finite(qr)))
        issues[[length(issues) + 1L]] <- .sk_issue(
          "warning", "gamlss_nonfinite_residuals",
          "GAMLSS residuals contain non-finite values; inspect fitted distribution and observations."
        )
    }
  }

  if (inherits(model, "geeglm")) {
    id <- tryCatch(model$id, error = function(e) NULL)
    corstr <- tryCatch(model$corstr, error = function(e) NULL)
    if (is.null(corstr)) corstr <- tryCatch(model$geese$corstr, error = function(e) NULL)
    details$working.correlation <- corstr
    if (length(id)) {
      id <- as.character(id)
      details$n.clusters <- length(unique(id))
      details$cluster.size <- summary(as.numeric(table(id)))
      contiguous <- length(rle(id)$values) == length(unique(id))
      details$clusters.contiguous <- contiguous
      if (!contiguous)
        issues[[length(issues) + 1L]] <- .sk_issue(
          "error", "gee_noncontiguous_clusters",
          "GEE cluster identifiers are not contiguous in row order; geeglm requires observations from each cluster to occur in contiguous blocks."
        )
      if (details$n.clusters < min.clusters)
        issues[[length(issues) + 1L]] <- .sk_issue(
          "warning", "gee_few_clusters",
          paste0("The GEE fit has only ", details$n.clusters,
                 " clusters; sandwich covariance inference may be inaccurate in small samples. Use sensitivity analyses and interpret partitions cautiously.")
        )
    }
    vr <- tryCatch(model$geese$vbeta, error = function(e) NULL)
    vn <- tryCatch(model$geese$vbeta.naiv, error = function(e) NULL)
    details$robust.vcov.finite <- !is.null(vr) && all(is.finite(vr))
    details$naive.vcov.finite <- !is.null(vn) && all(is.finite(vn))
    if (!is.null(vr) && any(!is.finite(vr)))
      issues[[length(issues) + 1L]] <- .sk_issue("error", "gee_nonfinite_robust_vcov",
                                                  "The robust GEE covariance matrix contains non-finite values.")
  }

  if (inherits(model, "betareg")) {
    conv <- tryCatch(model$optim$convergence, error = function(e) NA_integer_)
    if (!is.finite(conv)) conv <- tryCatch(model$converged, error = function(e) NA)
    details$betareg.convergence <- conv
    if ((is.numeric(conv) && is.finite(conv) && conv != 0) || identical(conv, FALSE))
      issues[[length(issues) + 1L]] <- .sk_issue(
        "warning", "betareg_convergence",
        "The beta-regression optimizer did not report standard successful convergence."
      )
    y <- tryCatch(stats::model.response(stats::model.frame(model)), error = function(e) numeric())
    if (length(y)) {
      details$response.range <- range(y, na.rm = TRUE)
      if (any(y < 0 | y > 1, na.rm = TRUE))
        issues[[length(issues) + 1L]] <- .sk_issue("error", "betareg_outside_unit_interval",
                                                    "The beta-regression response contains values outside [0, 1].")
    }
  }

  if (inherits(model, c("clm", "clmm"))) {
    H <- tryCatch(model$Hessian, error = function(e) NULL)
    if (!is.null(H) && all(is.finite(H))) {
      ev <- tryCatch(eigen((H + t(H))/2, symmetric = TRUE, only.values = TRUE)$values,
                     error = function(e) numeric())
      if (length(ev)) {
        details$ordinal.hessian.min.eigen <- min(ev)
        details$ordinal.hessian.condition <- if (min(abs(ev)) <= .Machine$double.eps) Inf else max(abs(ev))/min(abs(ev))
        if (min(ev) <= 0)
          issues[[length(issues) + 1L]] <- .sk_issue(
            "warning", "ordinal_nonpositive_hessian",
            "The ordinal-model Hessian is not positive definite; standard errors and post-model grouping require review."
          )
      }
    }
    conv <- tryCatch(model$optRes$convergence, error = function(e) NA_integer_)
    if (length(conv) == 0L || !is.finite(conv)) conv <- tryCatch(model$convergence$code, error = function(e) NA_integer_)
    if (length(conv) == 0L) conv <- NA_integer_
    details$ordinal.convergence.code <- conv
    if (is.finite(conv) && conv != 0)
      issues[[length(issues) + 1L]] <- .sk_issue(
        "warning", "ordinal_convergence",
        paste0("The ordinal-model optimizer convergence code is ", conv, ".")
      )
  }

  if (inherits(model, "gam")) {
    conv <- tryCatch(isTRUE(model$converged), error = function(e) NA)
    details$gam.converged <- conv
    if (isFALSE(conv))
      issues[[length(issues) + 1L]] <- .sk_issue("error", "gam_not_converged",
                                                  "The GAM did not converge.")
    sp <- tryCatch(model$sp, error = function(e) numeric())
    details$gam.smoothing.parameters <- sp
    if (length(sp) && any(!is.finite(sp) | sp < 0))
      issues[[length(issues) + 1L]] <- .sk_issue(
        "warning", "gam_smoothing_parameter",
        "At least one GAM smoothing parameter is non-finite or negative."
      )
    rank <- tryCatch(model$rank, error = function(e) NULL)
    if (is.null(rank)) rank <- NA_integer_
    pcoef <- length(tryCatch(stats::coef(model), error = function(e) numeric()))
    details$gam.rank <- rank
    details$gam.ncoef <- pcoef
    if (is.finite(rank) && is.finite(pcoef) && pcoef > 0 && rank < pcoef)
      issues[[length(issues) + 1L]] <- .sk_issue(
        "warning", "gam_rank_deficiency",
        "The GAM coefficient system is rank deficient; verify estimability of requested factor EMMs."
      )
  }

  if (isTRUE(simulate) && inherits(model, c("glmerMod", "glmmTMB"))) {
    if (requireNamespace("DHARMa", quietly = TRUE)) {
      sim <- tryCatch(DHARMa::simulateResiduals(model, n = as.integer(nsim), plot = FALSE),
                      error = function(e) e)
      if (inherits(sim, "error")) {
        issues[[length(issues) + 1L]] <- .sk_issue(
          "warning", "dharma_failed",
          paste("DHARMa simulation failed:", conditionMessage(sim))
        )
      } else {
        unif <- tryCatch(DHARMa::testUniformity(sim), error = function(e) NULL)
        disp <- tryCatch(DHARMa::testDispersion(sim), error = function(e) NULL)
        details$DHARMa <- list(
          uniformity.p = if (!is.null(unif)) unif$p.value else NA_real_,
          dispersion.p = if (!is.null(disp)) disp$p.value else NA_real_
        )
        if (!is.null(unif) && is.finite(unif$p.value) && unif$p.value < .01)
          issues[[length(issues) + 1L]] <- .sk_issue(
            "warning", "dharma_uniformity",
            "DHARMa indicates a strong residual-distribution departure (p < 0.01)."
          )
        if (!is.null(disp) && is.finite(disp$p.value) && disp$p.value < .01)
          issues[[length(issues) + 1L]] <- .sk_issue(
            "warning", "dharma_dispersion",
            "DHARMa indicates a strong dispersion departure (p < 0.01)."
          )
      }
    } else {
      issues[[length(issues) + 1L]] <- .sk_issue(
        "info", "dharma_not_installed",
        "simulate=TRUE was requested, but package 'DHARMa' is not installed."
      )
    }
  }

  issues <- .sk_bind_issues(issues)
  status <- if (any(issues$severity == "error")) "fail" else if (any(issues$severity == "warning")) "review" else "ok"
  structure(list(status = status, issues = issues, details = details,
                 call = match.call()), class = "SK.preflight")
}

#' @export
print.SK.preflight <- function(x, ...) {
  cat("ScottKnottX model pre-flight\n")
  cat("Status:", toupper(x$status), "\n")
  if (!nrow(x$issues)) {
    cat("No pre-flight issues were detected by the implemented checks.\n")
  } else {
    print(x$issues, row.names = FALSE)
  }
  invisible(x)
}
