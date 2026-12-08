# Advanced generalized inference layer -----------------------------------------
# This file intentionally loads late and supersedes selected development helpers
# from generalized-core.R while preserving the public SK() API.

# Numerical delta-method VCOV recovery when emmeans VCOV is unavailable ----------
.sk_delta_vcov_from_model <- function(model, emm.obj, theta, which, by = NULL,
                                      component = NULL, what = NULL, emm.args = list()) {
  model.V <- as.matrix(stats::vcov(model))
  if (!all(is.finite(model.V))) stop("Model VCOV is not finite.")
  p <- nrow(model.V)
  n <- length(theta)
  eps <- 1e-5
  J <- matrix(0, nrow = n, ncol = p)
  for (k in seq_len(p)) {
    beta_plus <- beta_minus <- stats::coef(model)
    beta_plus[k] <- beta_plus[k] + eps
    beta_minus[k] <- beta_minus[k] - eps
    # perturbed emmeans for each direction
    theta_plus <- tryCatch(.sk_perturbed_emm(model, beta_plus, emm.obj, which, by, component, what, emm.args),
                           error = function(e) rep(NA_real_, n))
    theta_minus <- tryCatch(.sk_perturbed_emm(model, beta_minus, emm.obj, which, by, component, what, emm.args),
                            error = function(e) rep(NA_real_, n))
    if (all(is.finite(theta_plus)) && all(is.finite(theta_minus)))
      J[, k] <- (theta_plus - theta_minus) / (2 * eps)
  }
  V <- J %*% model.V %*% t(J)
  V
}

.sk_perturbed_emm <- function(model, beta_new, emm.obj, which, by, component, what, emm.args) {
  m2 <- model
  m2$coefficients <- beta_new
  if (inherits(m2, c("lm", "glm"))) {
    X <- stats::model.matrix(stats::formula(model), data = tryCatch(stats::model.frame(model), error = function(e) stats::model.frame(m2)))
    eta <- drop(X %*% beta_new)
    if (inherits(m2, "glm")) {
      m2$linear.predictors <- eta
      m2$fitted.values <- m2$family$linkinv(eta)
    } else {
      m2$fitted.values <- eta
    }
  }
  e2 <- tryCatch(.sk_emmeans_base(m2, which = which, by = by, component = component,
                                   what = what, at = NULL, weights = "equal",
                                   emm.args = emm.args, averaging.scale = "response"),
                 error = function(e) NULL)
  if (is.null(e2)) return(rep(NA_real_, length(tryCatch(as.data.frame(summary(emm.obj))$emmean, error = function(e) rep(NA, nrow(as.data.frame(summary(emm.obj))))))))
  s2 <- as.data.frame(summary(e2))
  ec <- .sk_estimate_column(s2)
  # Match by labels to preserve ordering
  labs_orig <- .sk_make_labels(as.data.frame(summary(emm.obj)), .sk_label_vars(which))
  labs_new <- .sk_make_labels(s2, .sk_label_vars(which))
  ii <- match(labs_orig, labs_new)
  if (anyNA(ii)) return(rep(NA_real_, length(labs_orig)))
  s2[[ec]][ii]
}

.sk_scale <- function(x, choices = c("model", "response"), arg = "scale") {
  if (is.null(x)) return(choices[1L])
  x <- as.character(x)[1L]
  if (x == "link") x <- "model"
  if (!x %in% choices)
    stop("'", arg, "' must be one of: ", paste(choices, collapse = ", "), ".", call. = FALSE)
  x
}

.sk_emmeans_base <- function(model, which, by = NULL, component = NULL,
                             what = NULL, at = NULL, weights = "equal",
                             emm.args = list(), averaging.scale = c("model", "response")) {
  averaging.scale <- match.arg(averaging.scale)
  specs.arg <- which
  if (is.character(which) && length(which) == 1L) {
    vars <- .sk_label_vars(which)
    if (length(vars) > 1L) specs.arg <- vars
  }
  # GAMLSS models store data references (e.g. `data = d`) that emmeans'
  # recover_data() and gamlss' own vcov() resolve by name. vcov.gamlss()
  # -> gen.likelihood() unconditionally calls get(<data symbol>) on the
  # search path (the retrieved data are not otherwise used there), which
  # fails for models fitted inside a function or a testthat block, where
  # the symbol is not resolvable. The lookup is avoided by working on a
  # local copy of the model whose call no longer names the data symbol
  # (copy-on-modify: the user's model object is untouched), while the
  # model frame is supplied explicitly as `data` to emmeans, whose
  # ref_grid() forwards it to recover_data(). Nothing is assigned into
  # any environment and nothing is attached to the search path.
  gamlss.mf <- if (inherits(model, "gamlss"))
    tryCatch(stats::model.frame(model), error = function(e) NULL) else NULL
  if (!is.null(gamlss.mf)) model$call$data <- NULL
  args <- c(list(object = model, specs = specs.arg), emm.args)
  if (!is.null(gamlss.mf) && is.null(args$data)) args$data <- gamlss.mf
  if (!is.null(by)) args$by <- by
  if (!is.null(component)) args$component <- component
  if (!is.null(what)) args$what <- what
  if (!is.null(at)) args$at <- at
  if (!is.null(weights)) args$weights <- weights
  if (averaging.scale == "response") args$regrid <- "response"
  do.call(emmeans::emmeans, args)
}

.sk_mc_defaults <- function(engine = c("mvnorm", "bootstrap")) {
  engine <- match.arg(engine)
  if (engine == "bootstrap")
    list(min.B = 499L, max.B = 9999L, batch = 250L, target.mcse = 0.003)
  else
    list(min.B = 999L, max.B = 19999L, batch = 1000L, target.mcse = 0.002)
}

.sk_mc_control <- function(engine, B = NULL, mc.control = list()) {
  z <- utils::modifyList(.sk_mc_defaults(engine), mc.control)
  if (!is.null(B)) {
    B <- as.integer(B)[1L]
    if (!is.finite(B) || B < 1L) stop("'B' must be a positive integer.")
    z$min.B <- B; z$max.B <- B; z$batch <- min(z$batch, B)
  }
  z$min.B <- as.integer(z$min.B); z$max.B <- as.integer(z$max.B)
  z$batch <- as.integer(z$batch); z$target.mcse <- as.numeric(z$target.mcse)
  if (z$min.B < 99L) warning("min.B < 99 gives coarse Monte Carlo p-values.", call. = FALSE)
  if (z$max.B < z$min.B) stop("mc.control$max.B must be >= min.B.")
  if (z$batch < 1L) stop("mc.control$batch must be positive.")
  if (!is.finite(z$target.mcse) || z$target.mcse <= 0)
    stop("mc.control$target.mcse must be positive.")
  z
}

.sk_mc_adaptive <- function(Wobs, draw.fun, alpha, control) {
  n <- 0L; exceed <- 0L
  repeat {
    b <- min(control$batch, control$max.B - n)
    if (b <= 0L) break
    w <- draw.fun(b)
    w <- w[is.finite(w)]
    if (length(w)) {
      n <- n + length(w)
      exceed <- exceed + sum(w >= Wobs)
    } else {
      # Count attempted simulations only if the caller cannot provide any valid draw.
      n <- n + b
    }
    p <- (1 + exceed) / (n + 1)
    mcse <- sqrt(max(p * (1 - p), .Machine$double.eps) / (n + 1))
    stable <- abs(p - alpha) > 2.576 * mcse
    if (n >= control$min.B && mcse <= control$target.mcse && stable) break
    if (n >= control$max.B) break
  }
  list(p.value = (1 + exceed) / (n + 1), B.used = n,
       MCSE = sqrt(max(((1 + exceed) / (n + 1)) * (1 - (1 + exceed) / (n + 1)),
                       .Machine$double.eps) / (n + 1)),
       stopped.early = n < control$max.B)
}

.sk_mvn_selected_W <- function(B, V, split.criterion) {
  n <- nrow(V)
  S <- .sk_mvn_draw(B, V)
  vapply(seq_len(nrow(S)), function(b) {
    ord <- order(S[b, ], decreasing = TRUE, na.last = NA)
    if (length(ord) != n) return(NA_real_)
    cs <- .sk_candidate_stats(S[b, ord], V[ord, ord, drop = FALSE], split.criterion)
    if (!nrow(cs)) return(0)
    cs$W[which.max(cs$objective)]
  }, numeric(1))
}

.sk_pinv <- function(A, tol = sqrt(.Machine$double.eps)) {
  A <- as.matrix(A)
  ee <- eigen((A + t(A)) / 2, symmetric = TRUE)
  keep <- ee$values > tol * max(abs(ee$values), 1)
  if (!any(keep)) return(matrix(0, nrow(A), ncol(A)))
  ee$vectors[, keep, drop = FALSE] %*%
    diag(1 / ee$values[keep], sum(keep)) %*%
    t(ee$vectors[, keep, drop = FALSE])
}

.sk_fixed_beta_vcov <- function(model) {
  if (inherits(model, c("lmerMod", "glmerMod"))) {
    if (!requireNamespace("lme4", quietly = TRUE)) stop("Package 'lme4' is required.")
    b <- lme4::fixef(model)
    V <- as.matrix(stats::vcov(model))
    return(list(beta = as.numeric(b), names = names(b), V = V))
  }
  if (inherits(model, c("lm", "glm", "negbin"))) {
    b <- stats::coef(model)
    V <- as.matrix(stats::vcov(model))
    return(list(beta = as.numeric(b), names = names(b), V = V))
  }
  # betareg: only the mean submodel enters the link-scale EMM linfct; the
  # precision coefficients are nuisance parameters (see
  # R/bootstrap-extensions.R). gam needs no branch: it inherits "glm".
  if (inherits(model, "betareg")) return(.sk_betareg_mean_beta_vcov(model))
  stop("Constraint-based parametric bootstrap is currently supported only for ",
       "lm/glm/negbin/lmerMod/glmerMod/gam models and for betareg with ",
       "target='link', not for class '",
       paste(class(model), collapse = "/"),
       "'. Use engine='mvnorm' (covariance-aware calibration) or ",
       "engine='chisq' for diagnostics only.", call. = FALSE)
}

# Guard against degenerate EMM covariance matrices ---------------------------------
# A (numerically) zero covariance matrix means no standard error is available:
# split statistics would be infinite/undefined and the partition would be
# noise. This happens in practice when the selected covariance estimator was
# never computed by the model fit -- e.g. a 'geeglm' fit queried with
# vcov.method = "vbeta.j1s"/"vbeta.fij", where m$geese$vbeta.j1s is
# identically zero unless the model was fitted with std.err = "j1s" (for
# vbeta.j1s) or "fij" (for vbeta.fij). Note std.err = "jack" does NOT
# populate those matrices: it makes summary()/vcov() use jackknife standard
# errors, but emmeans reads the named vbeta.j1s/vbeta.fij slots, which stay
# zero. Fail loudly instead of partitioning.
.sk_check_emm_vcov <- function(V, model = NULL, stratum = NULL, hint = NULL) {
  where <- if (is.null(stratum) || identical(stratum, ".__all__")) "" else
    paste0(" (stratum '", stratum, "')")
  if (is.null(V) || !all(is.finite(V)))
    stop("The EMM covariance matrix", where,
         " contains non-finite values and could not be recovered. Check the ",
         "covariance estimator selected for this model and the model fit. ",
         "No partition was produced.", call. = FALSE)
  if (max(abs(V)) == 0 || all(diag(V) <= 0)) {
    cause <- if (!is.null(hint)) {
      hint
    } else if (inherits(model, "geeglm")) {
      paste0("For a 'geeglm' fit this usually means the requested covariance ",
             "estimator was never computed: the jackknife estimators ",
             "'vbeta.j1s'/'vbeta.fij' are identically zero unless the model ",
             "was fitted with std.err = \"j1s\" (for 'vbeta.j1s') or ",
             "\"fij\" (for 'vbeta.fij'). Use a computed estimator ",
             "such as vcov.method = \"robust\" (or refit with the matching ",
             "std.err) instead.")
    } else {
      paste0("Check the covariance estimator selected for this model ",
             "(for example the 'vcov.method' passed to emmeans) and ",
             "whether that estimator was actually computed by the fit.")
    }
    stop("The EMM covariance matrix", where,
         " is (numerically) zero, so no standard error is available and no ",
         "split statistic can be computed. ", cause, " No partition was produced.",
         call. = FALSE)
  }
  invisible(V)
}

.sk_constrained_beta <- function(model, node.emm) {
  bv <- .sk_fixed_beta_vcov(model)
  L <- tryCatch(methods::slot(node.emm, "linfct"), error = function(e) NULL)
  if (is.null(L) || nrow(L) < 2L)
    stop("The EMM linear-function matrix required for constrained bootstrap is unavailable. ",
         "The constrained bootstrap needs that matrix to express the node null ",
         "hypothesis as linear restrictions on fixed-effect coefficients; ",
         "use engine='mvnorm' instead.", call. = FALSE)
  if (ncol(L) != length(bv$beta))
    stop("The EMM linear-function matrix does not align with the model fixed-effect coefficients; ",
         "constrained bootstrap is unavailable for this model/grid. ",
         "Use engine='mvnorm' instead.", call. = FALSE)
  A <- L[-1L, , drop = FALSE] - matrix(L[1L, ], nrow = nrow(L) - 1L,
                                       ncol = ncol(L), byrow = TRUE)
  AVA <- A %*% bv$V %*% t(A)
  adj <- bv$V %*% t(A) %*% .sk_pinv(AVA) %*% (A %*% bv$beta)
  as.numeric(bv$beta - adj)
}

.sk_simulate_constrained <- function(model, beta0, nsim) {
  if (inherits(model, c("lmerMod", "glmerMod"))) {
    theta <- lme4::getME(model, "theta")
    np <- list(theta = theta, beta = beta0)
    if (inherits(model, "lmerMod")) np$sigma <- stats::sigma(model)
    return(as.data.frame(stats::simulate(model, nsim = nsim, newparams = np)))
  }
  # betareg: simulate.betareg() reads the mean from fitted.values, so the
  # generic coefficient-only path would silently simulate from the fitted
  # (unrestricted) model; see R/bootstrap-extensions.R.
  if (inherits(model, "betareg"))
    return(.sk_betareg_simulate_constrained(model, beta0, nsim))
  m0 <- model
  names(beta0) <- names(stats::coef(model))
  m0$coefficients <- beta0
  X <- stats::model.matrix(model)
  off <- tryCatch(stats::model.offset(stats::model.frame(model)), error = function(e) NULL)
  if (is.null(off)) off <- rep(0, nrow(X))
  eta <- drop(X %*% beta0 + off)
  if (inherits(model, "glm")) {
    m0$linear.predictors <- eta
    m0$fitted.values <- model$family$linkinv(eta)
  } else {
    m0$fitted.values <- eta
  }
  as.data.frame(stats::simulate(m0, nsim = nsim))
}

.sk_bootstrap_selected_W <- function(model, node.emm, node.labels, which, by = NULL,
                                     inference.scale, averaging.scale,
                                     component, what, at, weights, emm.args,
                                     split.criterion, B) {
  if (inherits(model, c("glmmTMB", "gamlss")))
    stop("Constraint-based bootstrap is not enabled for class '",
         paste(class(model), collapse = "/"),
         "' in this version; use engine='mvnorm'.", call. = FALSE)
  if (averaging.scale != "model" || inference.scale != "model")
    stop("Constraint-based bootstrap currently requires averaging.scale='model' and inference.scale='model' so that linear EMM constraints map exactly to fixed-effect coefficients. ",
         "Use engine='mvnorm' (or engine='chisq' for diagnostics only) for response-scale analyses.", call. = FALSE)
  beta0 <- .sk_constrained_beta(model, node.emm)
  sim <- .sk_simulate_constrained(model, beta0, B)
  form <- tryCatch(stats::formula(model), error = function(e) NULL)
  if (is.null(form) || !is.symbol(form[[2L]]))
    stop("Constraint-based bootstrap currently requires a simple univariate response in the model formula. ",
         "Use engine='mvnorm' instead.", call. = FALSE)
  response <- as.character(form[[2L]])
  dat <- tryCatch(stats::model.frame(model), error = function(e) NULL)
  if (is.null(dat) || !response %in% names(dat))
    stop("Could not reconstruct the model frame for constrained bootstrap. ",
         "Use engine='mvnorm' instead.", call. = FALSE)

  vals <- rep(NA_real_, ncol(sim))
  for (b in seq_len(ncol(sim))) {
    db <- dat; db[[response]] <- sim[[b]]
    fitb <- tryCatch(suppressWarnings(stats::update(model, data = db)), error = function(e) NULL)
    if (is.null(fitb)) next
    eb <- tryCatch(.sk_emmeans_base(fitb, which = which, by = by, component = component,
                                    what = what, at = at, weights = weights,
                                    emm.args = emm.args,
                                    averaging.scale = averaging.scale), error = function(e) NULL)
    if (is.null(eb)) next
    sb <- tryCatch(as.data.frame(summary(eb)), error = function(e) NULL)
    if (is.null(sb)) next
    labs <- .sk_make_labels(sb, unique(c(.sk_label_vars(which), by)))
    ii <- match(node.labels, labs)
    if (anyNA(ii)) next
    en <- eb[ii]
    ss <- as.data.frame(summary(en))
    th <- ss[[.sk_estimate_column(ss)]]
    VV <- tryCatch(as.matrix(stats::vcov(en)), error = function(e) NULL)
    if (is.null(VV) || any(!is.finite(VV))) next
    ord <- order(th, decreasing = TRUE, na.last = NA)
    cs <- .sk_candidate_stats(th[ord], VV[ord, ord, drop = FALSE], split.criterion)
    if (nrow(cs)) vals[b] <- cs$W[which.max(cs$objective)]
  }
  vals[is.finite(vals)]
}

.sk_family_nodes <- function(n) {
  n <- as.integer(n)
  ifelse(n <= 1L, 0, n * (n - 1) / 2)
}

.sk_adjust_alpha <- function(alpha, m = 1, method = c("none", "bonferroni", "sidak")) {
  method <- match.arg(method)
  m <- max(1, as.numeric(m))
  switch(method,
         none = alpha,
         bonferroni = alpha / m,
         sidak = 1 - (1 - alpha)^(1 / m))
}

.sk_partition_generalized <- function(theta, V, labels, sig.level = 0.05,
                                      engine = c("mvnorm", "bootstrap", "chisq"),
                                      B = NULL, mc.control = list(),
                                      split.criterion = c("wald", "between"),
                                      criterion = c("significance", "both", "effect_size"),
                                      min.effect = 0,
                                      effect.scale = c("absolute", "relative"),
                                      alpha.method = c("inherit", "spend"),
                                      model = NULL, which = NULL,
                                      inference.scale = "model", averaging.scale = "model",
                                      component = NULL, what = NULL, at = NULL,
                                      weights = "equal", emm.args = list(), seed = NULL,
                                      emm.ordered = NULL, bootstrap.labels = labels, by = NULL,
                                      family.scope = c("node", "stratum", "analysis", "global"),
                                      multiplicity = c("none", "bonferroni", "sidak"),
                                      family.size = 1L, nominal.alpha = sig.level) {
  engine <- match.arg(engine); split.criterion <- match.arg(split.criterion)
  criterion <- match.arg(criterion); effect.scale <- match.arg(effect.scale)
  alpha.method <- match.arg(alpha.method); family.scope <- match.arg(family.scope)
  multiplicity <- match.arg(multiplicity)
  # Defense in depth: never calibrate splits from a degenerate covariance,
  # whichever caller supplied V (see .sk_check_emm_vcov() and the guard in
  # .sk_build_result(), which also covers the linfct- and delta-method
  # recovery paths that feed V here).
  .sk_check_emm_vcov(V, model = model)
  if (engine == "chisq")
    warning("engine='chisq' does not calibrate data-driven split selection; use 'mvnorm' or constrained 'bootstrap' for confirmatory work.", call. = FALSE)
  mc <- if (engine %in% c("mvnorm", "bootstrap")) .sk_mc_control(engine, B, mc.control) else NULL

  n <- length(theta); grp <- integer(n); next.group <- 0L
  stats.list <- list(); clusters <- list(); node.counter <- 0L

  recurse <- function(idx, depth, alpha.node) {
    node.counter <<- node.counter + 1L; node.id <- node.counter
    if (length(idx) == 1L) {
      next.group <<- next.group + 1L; grp[idx] <<- next.group; return(invisible(NULL))
    }
    th <- theta[idx]; VV <- V[idx, idx, drop = FALSE]
    cs <- .sk_candidate_stats(th, VV, split.criterion)
    best <- which.max(cs$objective); split <- cs$split[best]
    Wobs <- cs$W[best]; delta <- cs$delta[best]; se <- cs$SE[best]
    left <- idx[seq_len(split)]; right <- idx[(split + 1L):length(idx)]

    mcres <- list(p.value = NA_real_, B.used = 0L, MCSE = NA_real_, stopped.early = FALSE)
    if (criterion != "effect_size") {
      if (engine == "chisq") {
        mcres$p.value <- stats::pchisq(Wobs, df = 1, lower.tail = FALSE)
      } else if (engine == "mvnorm") {
        mcres <- .sk_mc_adaptive(
          Wobs,
          draw.fun = function(b) .sk_mvn_selected_W(b, VV, split.criterion),
          alpha = alpha.node, control = mc
        )
      } else {
        if (is.null(emm.ordered)) stop("Internal EMM grid unavailable for constrained bootstrap.")
        node.emm <- emm.ordered[idx]
        mcres <- .sk_mc_adaptive(
          Wobs,
          draw.fun = function(b) .sk_bootstrap_selected_W(
            model, node.emm = node.emm, node.labels = bootstrap.labels[idx], which = which, by = by,
            inference.scale = inference.scale, averaging.scale = averaging.scale,
            component = component, what = what, at = at, weights = weights,
            emm.args = emm.args, split.criterion = split.criterion, B = b
          ),
          alpha = alpha.node, control = mc
        )
      }
    }

    p <- mcres$p.value
    eff <- .sk_effect_value(delta, th, effect.scale)
    sig.ok <- is.finite(p) && p <= alpha.node
    eff.ok <- is.finite(eff) && eff >= min.effect
    accept <- switch(criterion, significance = sig.ok, both = sig.ok && eff.ok,
                     effect_size = eff.ok)

    clusters[[length(clusters) + 1L]] <<- paste(paste(labels[left], collapse = " "),
                                                paste(labels[right], collapse = " "), sep = ",")
    stats.list[[length(stats.list) + 1L]] <<- data.frame(
      Node = node.id, Depth = depth, N = length(idx), Split = split,
      W = Wobs, Delta = delta, SE = se, P.value = p,
      Alpha = alpha.node, Nominal.alpha = nominal.alpha,
      Family.scope = family.scope, Multiplicity = multiplicity,
      Family.size = family.size, Effect = eff, Accepted = accept,
      Engine = engine, B.used = mcres$B.used, MCSE = mcres$MCSE,
      MC.stopped.early = mcres$stopped.early, stringsAsFactors = FALSE
    )
    if (isTRUE(accept)) {
      child.alpha <- if (alpha.method == "spend") alpha.node / 2 else alpha.node
      recurse(left, depth + 1L, child.alpha); recurse(right, depth + 1L, child.alpha)
    } else {
      next.group <<- next.group + 1L; grp[idx] <<- next.group
    }
    invisible(NULL)
  }

  .sk_with_seed(seed, recurse(seq_len(n), 0L, sig.level))
  stat <- if (length(stats.list)) do.call(rbind, stats.list) else data.frame()
  names(clusters) <- if (nrow(stat)) paste0("Clus", seq_along(clusters)) else character()
  list(group = grp, stat = stat, clus = clusters)
}

.sk_build_result <- function(model, emm, which, by = NULL,
                             sig.level = 0.05, round = 2,
                             engine = c("mvnorm", "bootstrap", "chisq"), B = NULL,
                             mc.control = list(),
                             averaging.scale = c("model", "response"),
                             inference.scale = c("model", "response"),
                             display.scale = c("response", "model"),
                             split.criterion = c("wald", "between"),
                             criterion = c("significance", "both", "effect_size"),
                             min.effect = 0, effect.scale = c("absolute", "relative"),
                             alpha.method = c("inherit", "spend"),
                             family.scope = c("node", "stratum", "analysis", "global"),
                             multiplicity = c("none", "bonferroni", "sidak"),
                             family.size.override = NULL,
                             component = NULL, what = NULL, target = "parameter",
                             at = NULL, weights = "equal", emm.args = list(), seed = NULL,
                             preflight = NULL, estimand.extra = list()) {
  engine <- match.arg(engine); averaging.scale <- match.arg(averaging.scale)
  inference.scale <- match.arg(inference.scale); display.scale <- match.arg(display.scale)
  split.criterion <- match.arg(split.criterion); criterion <- match.arg(criterion)
  effect.scale <- match.arg(effect.scale); alpha.method <- match.arg(alpha.method)
  family.scope <- match.arg(family.scope); multiplicity <- match.arg(multiplicity)

  base.sum <- as.data.frame(summary(emm, infer = c(TRUE, TRUE), level = 1 - sig.level))
  by.vars <- if (is.null(by)) character() else by
  if (length(setdiff(by.vars, names(base.sum))))
    stop("Conditioning variable(s) are absent from the EMM grid.")
  strata.key <- if (!length(by.vars)) rep(".__all__", nrow(base.sum)) else
    apply(base.sum[, by.vars, drop = FALSE], 1L, paste, collapse = " | ")
  split.rows <- split(seq_len(nrow(base.sum)), strata.key, drop = TRUE)
  which.vars <- .sk_label_vars(which)
  if (length(setdiff(which.vars, names(base.sum))))
    stop("Grouping variable(s) are absent from the EMM grid.")

  stratum.family <- vapply(split.rows, function(ii) .sk_family_nodes(length(ii)), numeric(1))
  analysis.family <- sum(stratum.family)
  global.family <- if (is.null(family.size.override)) analysis.family else family.size.override
  out.list <- vector("list", length(split.rows)); names(out.list) <- names(split.rows)

  for (s in seq_along(split.rows)) {
    idx <- split.rows[[s]]; esub0 <- emm[idx]
    esub <- if (inference.scale == "response" && !inherits(esub0, "SK.functional.grid"))
      .sk_regrid_response(esub0) else esub0
    if (inherits(esub0, "SK.functional.grid")) esub <- esub0
    asum <- as.data.frame(summary(esub, infer = c(TRUE, TRUE), level = 1 - sig.level))
    if (inherits(esub0, "SK.functional.grid")) {
      dsum <- as.data.frame(summary(esub0, infer = c(TRUE, TRUE), level = 1 - sig.level))
    } else {
      dtype <- if (display.scale == "response") "response" else "link"
      dsum <- as.data.frame(summary(esub0, infer = c(TRUE, TRUE), type = dtype,
                                    level = 1 - sig.level))
    }
    a.col <- .sk_estimate_column(asum); d.col <- .sk_estimate_column(dsum)
    theta <- asum[[a.col]]; V <- tryCatch(as.matrix(stats::vcov(esub)),
                                           error = function(e) NULL)
    if (is.null(V) || !all(is.finite(V))) {
      # Attempt to recover VCOV from the model vcov via the linear-function matrix
      L <- tryCatch(methods::slot(esub, "linfct"), error = function(e) NULL)
      model.V <- tryCatch(as.matrix(stats::vcov(model)), error = function(e) NULL)
      if (!is.null(L) && !is.null(model.V) && ncol(L) == nrow(model.V) && all(is.finite(model.V))) {
        V <- L %*% model.V %*% t(L)
      }
      if (is.null(V) || !all(is.finite(V))) {
        # Last resort: numerical delta-method VCOV from the model
        V <- tryCatch(.sk_delta_vcov_from_model(model, esub, theta, which, by, component, what, emm.args),
                      error = function(e) NULL)
      }
    }
    # Whatever the source of V (direct emmeans vcov, linfct recovery, or the
    # numerical delta method above), refuse a non-finite or (numerically)
    # zero covariance instead of partitioning with undefined split
    # statistics. The hint names the estimator when it is known.
    .sk_check_emm_vcov(V, model = model, stratum = names(split.rows)[s],
                       hint = if (!is.null(emm.args$vcov.method))
                         paste0("The covariance estimator requested here was vcov.method = '",
                                emm.args$vcov.method, "'. For a 'geeglm' fit the jackknife ",
                                "estimators 'vbeta.j1s'/'vbeta.fij' are identically zero unless ",
                                "the model was fitted with std.err = \"j1s\" (for 'vbeta.j1s') or ",
                                "\"fij\" (for 'vbeta.fij'); use a computed ",
                                "estimator such as vcov.method = \"robust\" (or refit with the matching ",
                                "std.err) instead.") else NULL)
    labels <- .sk_make_labels(asum, which.vars)
    bootstrap.labels <- .sk_make_labels(asum, unique(c(which.vars, by.vars)))
    ord <- order(theta, decreasing = TRUE, na.last = NA)
    if (length(ord) != length(theta)) stop("Non-finite EMMs are not supported.")
    theta <- theta[ord]; V <- V[ord, ord, drop = FALSE]; labels <- labels[ord]
    bootstrap.labels <- bootstrap.labels[ord]
    asum <- asum[ord, , drop = FALSE]; dsum <- dsum[ord, , drop = FALSE]
    emm.ordered <- esub[ord]

    fam.size <- switch(family.scope,
                       node = 1,
                       stratum = stratum.family[s],
                       analysis = analysis.family,
                       global = global.family)
    alpha.eff <- .sk_adjust_alpha(sig.level, fam.size, multiplicity)
    part <- .sk_partition_generalized(
      theta, V, labels, sig.level = alpha.eff, engine = engine, B = B,
      mc.control = mc.control, split.criterion = split.criterion,
      criterion = criterion, min.effect = min.effect, effect.scale = effect.scale,
      alpha.method = alpha.method, model = model, which = which,
      inference.scale = inference.scale, averaging.scale = averaging.scale,
      component = component, what = what, at = at, weights = weights,
      emm.args = emm.args, seed = if (is.null(seed)) NULL else seed + s - 1L,
      emm.ordered = emm.ordered, bootstrap.labels = bootstrap.labels, by = by, family.scope = family.scope,
      multiplicity = multiplicity, family.size = fam.size,
      nominal.alpha = sig.level
    )

    gnum <- part$group; letters.g <- .sk_group_letters(gnum); ng <- max(gnum)
    gm <- matrix("", nrow = length(gnum), ncol = ng)
    for (i in seq_along(gnum)) gm[i, gnum[i]] <- letters.g[i]
    dest <- dsum[[d.col]]
    legacy.result <- data.frame(Means = format(round(dest, round), nsmall = round),
                                gm, check.names = FALSE, stringsAsFactors = FALSE)
    names(legacy.result) <- c("Means", paste0("G", seq_len(ng))); rownames(legacy.result) <- labels
    ci <- .sk_ci_columns(dsum)
    if (!is.null(dsum$df) && length(dsum$df) == nrow(dsum) && all(is.finite(dsum$df))) {
      crit <- stats::qt(1 - sig.level / 2, pmax(dsum$df, 1))
    } else {
      crit <- rep(stats::qnorm(1 - sig.level / 2), nrow(dsum))
    }
    lower <- if (!is.null(ci$lower)) dsum[[ci$lower]] else dest - crit * dsum$SE
    upper <- if (!is.null(ci$upper)) dsum[[ci$upper]] else dest + crit * dsum$SE
    dd <- dsum; dd$Group <- letters.g; dd$SK.numeric.group <- gnum
    dd$SK.analysis.estimate <- theta; dd$SK.analysis.SE <- asum$SE
    dd$SK.inference.scale <- inference.scale; dd$SK.averaging.scale <- averaging.scale
    dd$SK.component <- if (is.null(component)) NA_character_ else component
    dd$SK.target <- target

    id.vars <- unique(c(which.vars, by.vars)); id.vars <- id.vars[id.vars %in% names(dsum)]
    reps <- .sk_replicates(model, id.vars, dsum); if (!length(reps)) reps <- rep(NA_integer_, nrow(dsum))
    fac <- if (length(id.vars)) dsum[, id.vars, drop = FALSE] else data.frame(Level = labels)
    info <- list(Means = data.frame(fac, means = dest, check.names = FALSE),
                 mm = data.frame(fac, min = lower, max = upper, check.names = FALSE),
                 sd = data.frame(fac, linf_sd = dest - dsum$SE, lsup_sd = dest + dsum$SE, check.names = FALSE),
                 ic = data.frame(fac, linf_se = lower, lsup_se = upper, check.names = FALSE),
                 icpool = data.frame(fac, linf_sepool = lower, lsup_sepool = upper, check.names = FALSE))
    out <- list(Result = legacy.result, Sig.level = sig.level, Effective.alpha = alpha.eff,
                Replicates = reps)
    ref.meta <- if (inherits(esub0, "SK.functional.grid")) {
      list(grid.variables = names(esub0$table), grid.nrow = nrow(esub0$table),
           grid = esub0$table[, intersect(unique(c(which.vars, by.vars)), names(esub0$table)), drop = FALSE],
           levels = NULL, transformation = "derived GAMLSS functional",
           emmeans.version = tryCatch(as.character(utils::packageVersion("emmeans")), error = function(e) NA_character_))
    } else {
      .sk_reference_grid_metadata(esub0, averaging.scale, inference.scale,
                                  display.scale, weights, at, emm.args)
    }
    estimand <- c(list(averaging.scale = averaging.scale, inference.scale = inference.scale,
                       display.scale = display.scale, weights = weights, at = at,
                       by = by, which = which, component = component, what = what,
                       target = target, reference.grid = ref.meta,
                       component.metadata = .sk_glmmtmb_component_metadata(component),
                       family.scope = family.scope, multiplicity = multiplicity,
                       family.size = fam.size, nominal.alpha = sig.level,
                       effective.alpha = alpha.eff), estimand.extra)
    out.list[[s]] <- structure(list(
      out = out, info = info, stat = part$stat, clus = part$clus, table = dd,
      emm = esub0, vcov = V, model = model, engine = engine,
      averaging.scale = averaging.scale, inference.scale = inference.scale,
      analysis.scale = if (inference.scale == "model") "link" else "response",
      display.scale = if (display.scale == "model") "link" else "response",
      which = which, by = by, component = component, what = what, target = target,
      criterion = criterion, min.effect = min.effect, effect.scale = effect.scale,
      alpha.method = alpha.method, family.scope = family.scope,
      multiplicity = multiplicity, family.size = fam.size,
      estimand = estimand, preflight = preflight
    ), class = c("SK.generalized", "SK", "list"))
  }
  if (length(out.list) == 1L) return(out.list[[1L]])
  structure(list(strata = out.list,
                 table = do.call(rbind, lapply(out.list, `[[`, "table")),
                 which = which, by = by, engine = engine, sig.level = sig.level,
                 family.scope = family.scope, multiplicity = multiplicity,
                 family.size = global.family, preflight = preflight),
            class = c("SK.by", "list"))
}

.sk_generalized_model <- function(model, which = NULL, by = NULL,
                                  sig.level = 0.05, round = 2,
                                  engine = c("mvnorm", "bootstrap", "chisq"), B = NULL,
                                  mc.control = list(),
                                  averaging.scale = c("model", "response"),
                                  inference.scale = c("model", "response"),
                                  analysis.scale = NULL,
                                  display.scale = c("response", "model", "link"),
                                  split.criterion = c("wald", "between"),
                                  criterion = c("significance", "both", "effect_size"),
                                  min.effect = 0, effect.scale = c("absolute", "relative"),
                                  alpha.method = c("inherit", "spend"),
                                  family.scope = c("node", "stratum", "analysis", "global"),
                                  multiplicity = c("none", "bonferroni", "sidak"),
                                  family.size.override = NULL,
                                  component = NULL, what = NULL, target = "parameter",
                                  target.prob = 0.5, threshold = NULL,
                                  functional.quadrature = 2048L,
                                  df.method = c("auto", "kenward-roger", "satterthwaite", "asymptotic"),
                                  preflight = c("warn", "stop", "none"),
                                  preflight.args = list(), at = NULL, weights = "equal",
                                  emm.args = list(), seed = NULL, call = NULL) {
  if (is.null(which)) {
    mf <- tryCatch(stats::model.frame(model), error = function(e) NULL)
    if (!is.null(mf) && ncol(mf) >= 2L) which <- names(mf)[2L]
    else stop("'which' must identify the factor to be partitioned.")
  }
  if (!is.character(which) || length(which) != 1L)
    stop("'which' must be one character string.")
  if (!is.null(by) && !is.character(by)) stop("'by' must be NULL or a character vector.")
  if (!is.numeric(sig.level) || length(sig.level) != 1L || sig.level <= 0 || sig.level >= 1)
    stop("'sig.level' must be between 0 and 1.")
  engine <- match.arg(engine); averaging.scale <- match.arg(averaging.scale)
  inference.scale <- match.arg(inference.scale); if (!is.null(analysis.scale)) inference.scale <- .sk_scale(analysis.scale)
  display.scale <- .sk_scale(display.scale[1L]); split.criterion <- match.arg(split.criterion)
  criterion <- match.arg(criterion); effect.scale <- match.arg(effect.scale)
  alpha.method <- match.arg(alpha.method); family.scope <- match.arg(family.scope)
  multiplicity <- match.arg(multiplicity); df.method <- match.arg(df.method)
  preflight <- match.arg(preflight)

  if (averaging.scale == "response" && inference.scale == "model")
    stop("inference.scale='model' is unavailable after response-scale regridding before averaging; use inference.scale='response'.")
  if (averaging.scale == "response" && display.scale == "model")
    stop("display.scale='model' is unavailable after response-scale regridding before averaging.")
  # Fail fast for constrained bootstrap requests that cannot work, instead of
  # failing lazily at the first tested node (or silently doing nothing when
  # criterion = "effect_size" never calibrates). GAMLSS is left to its own
  # branch below, which carries the more specific functional message.
  if (engine == "bootstrap") {
    if (averaging.scale != "model" || inference.scale != "model")
      stop("engine='bootstrap' requires averaging.scale='model' and inference.scale='model' ",
           "so that linear EMM constraints map exactly to fixed-effect coefficients. ",
           "Use engine='mvnorm' (or engine='chisq' for diagnostics only) for ",
           "response-scale analyses.", call. = FALSE)
    if (!inherits(model, c("lm", "glm", "negbin", "lmerMod", "glmerMod", "gamlss", "betareg")))
      stop("engine='bootstrap' is not supported for class '",
           paste(class(model), collapse = "/"),
           "'. Constrained bootstrap is currently supported only for ",
           "lm/glm/negbin/lmerMod/glmerMod/gam models and for betareg with ",
           "target='link'. Use engine='mvnorm' ",
           "(or engine='chisq' for diagnostics only).", call. = FALSE)
  }
  if (!is.null(component) && component %in% c("response", "cmean")) {
    averaging.scale <- "response"; inference.scale <- "response"; display.scale <- "response"
  }
  if (criterion != "significance" && effect.scale == "relative" && inference.scale == "model")
    warning("Relative practical-effect thresholds on a link/model scale are often difficult to interpret.", call. = FALSE)

  pf <- if (preflight == "none") NULL else do.call(SK_preflight, c(list(model = model), preflight.args))
  if (!is.null(pf) && pf$status == "fail" && preflight == "stop")
    stop("SK_preflight() detected model-level errors; resolve them before grouping.")
  if (!is.null(pf) && pf$status %in% c("fail", "review") && preflight == "warn")
    warning("SK_preflight() returned status '", pf$status, "'. Inspect result$preflight before interpreting groups.", call. = FALSE)

  if (inherits(model, "lmerMod") && df.method != "auto") emm.args$lmer.df <- df.method
  if (!inherits(model, "lmerMod") && df.method != "auto")
    warning("'df.method' currently affects lmerMod models through emmeans; it is ignored for this model class.", call. = FALSE)

  if (inherits(model, "gamlss") && target != "parameter") {
    if (engine == "bootstrap") stop("Derived GAMLSS functionals currently use the covariance-aware mvnorm/chisq engines, not constrained bootstrap.")
    fg <- .sk_gamlss_functional_grid(model, which = which, by = by, target = target,
                                     prob = target.prob, threshold = threshold,
                                     averaging.scale = averaging.scale, at = at,
                                     weights = weights, emm.args = emm.args,
                                     quadrature.n = functional.quadrature)
    extra <- list(gamlss.family = fg$family,
                  functional.definition = fg$functional.definition,
                  covariance.approximation = fg$covariance.approximation,
                  target.prob = target.prob, threshold = threshold)
    return(.sk_build_result(model, fg, which = which, by = by, sig.level = sig.level,
                            round = round, engine = engine, B = B, mc.control = mc.control,
                            averaging.scale = "response", inference.scale = "response",
                            display.scale = "response", split.criterion = split.criterion,
                            criterion = criterion, min.effect = min.effect,
                            effect.scale = effect.scale, alpha.method = alpha.method,
                            family.scope = family.scope, multiplicity = multiplicity,
                            family.size.override = family.size.override,
                            component = component, what = NULL, target = target,
                            at = at, weights = weights, emm.args = emm.args, seed = seed,
                            preflight = pf, estimand.extra = extra))
  }

  emm <- tryCatch(.sk_emmeans_base(model, which = which, by = by, component = component,
                                   what = what, at = at, weights = weights,
                                   emm.args = emm.args, averaging.scale = averaging.scale),
                  error = function(e) stop("Unable to construct the requested EMM grid: ",
                                           conditionMessage(e), call. = FALSE))
  res <- .sk_build_result(model, emm, which = which, by = by, sig.level = sig.level,
                          round = round, engine = engine, B = B, mc.control = mc.control,
                          averaging.scale = averaging.scale, inference.scale = inference.scale,
                          display.scale = display.scale, split.criterion = split.criterion,
                          criterion = criterion, min.effect = min.effect,
                          effect.scale = effect.scale, alpha.method = alpha.method,
                          family.scope = family.scope, multiplicity = multiplicity,
                          family.size.override = family.size.override,
                          component = component, what = what, target = target,
                          at = at, weights = weights, emm.args = emm.args, seed = seed,
                          preflight = pf,
                          estimand.extra = list(df.method = df.method))
  if (inherits(res, "SK.by")) {
    res$call <- call; for (i in seq_along(res$strata)) res$strata[[i]]$call <- call
  } else res$call <- call
  res
}

# Diagnostics now include model pre-flight, estimand and Monte Carlo information.
SK_diagnostics <- function(x, ...) {
  one <- function(z) {
    if (!inherits(z, "SK.generalized")) return(list(class = class(z), generalized = FALSE))
    ev <- eigen((z$vcov + t(z$vcov)) / 2, symmetric = TRUE, only.values = TRUE)$values
    list(generalized = TRUE, engine = z$engine, estimand = z$estimand,
         preflight = z$preflight,
         n.levels = nrow(z$table), n.groups = length(unique(z$table$SK.numeric.group)),
         vcov.min.eigen = min(ev), vcov.max.eigen = max(ev),
         vcov.condition = if (min(abs(ev)) <= .Machine$double.eps) Inf else max(abs(ev)) / min(abs(ev)),
         tested.nodes = nrow(z$stat), accepted.splits = if (nrow(z$stat)) sum(z$stat$Accepted) else 0L,
         monte.carlo = if (nrow(z$stat)) z$stat[, intersect(c("Node", "P.value", "B.used", "MCSE", "MC.stopped.early"), names(z$stat)), drop = FALSE] else data.frame())
  }
  if (inherits(x, "SK.list")) return(lapply(x$analyses, SK_diagnostics, ...))
  if (inherits(x, "SK.by")) return(lapply(x$strata, one))
  one(x)
}
