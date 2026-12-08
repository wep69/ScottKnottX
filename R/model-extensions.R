# Additional model adapters ----------------------------------------------------
# GEE, beta regression, ordinal models, and GAM factor effects.

.sk_response_name <- function(model) {
  f <- tryCatch(stats::formula(model), error = function(e) NULL)
  if (is.null(f) || length(f) < 3L) return(NULL)
  lhs <- f[[2L]]
  if (is.symbol(lhs)) return(as.character(lhs))
  vars <- all.vars(lhs)
  if (length(vars) == 1L) vars else NULL
}

.sk_factor_only_gam <- function(model, which) {
  vars <- .sk_label_vars(which)
  mf <- tryCatch(stats::model.frame(model), error = function(e) NULL)
  if (is.null(mf)) stop("The GAM model frame is unavailable; cannot verify that 'which' identifies factor effects.", call. = FALSE)
  missing <- setdiff(vars, names(mf))
  if (length(missing)) stop("Grouping variable(s) not found in the GAM model frame: ", paste(missing, collapse = ", "), call. = FALSE)
  bad <- vars[!vapply(mf[vars], function(z) is.factor(z) || is.character(z), logical(1))]
  if (length(bad)) {
    stop("SK.gam() currently partitions factor levels only. Continuous/smooth variable(s) detected in 'which': ",
         paste(bad, collapse = ", "), ". Use factor EMMs adjusted for smooths; functional smooth clustering is outside the current scope.", call. = FALSE)
  }
  invisible(TRUE)
}

#' Scott-KnottX for generalized estimating equations
#'
#' Uses estimated marginal means with a selected GEE covariance estimator and
#' the covariance-aware Scott-KnottX partitioning engine.
#'
#' @param x A fitted `geepack::geeglm` model.
#' @param which Factor or factor interaction to partition.
#' @param by Optional conditioning variables.
#' @param vcov.method Covariance estimator passed to `emmeans`; see the
#'   `geeglm` support in `emmeans`. The jackknife estimators
#'   `"vbeta.j1s"`/`"vbeta.fij"` are identically zero unless the model was
#'   fitted with the matching `std.err`: `std.err = "j1s"` for `"vbeta.j1s"`,
#'   `std.err = "fij"` for `"vbeta.fij"`. (`std.err = "jack"` makes
#'   `summary()`/`vcov()` use jackknife standard errors but does not populate
#'   the named slots `emmeans` reads.) With a zero covariance the analysis
#'   stops with an informative error instead of partitioning.
#' @param engine Inference engine; constrained bootstrap is not currently
#'   enabled for GEE fits: resampling whole clusters alone does not impose
#'   the node null that split calibration requires, and no null-centred
#'   cluster bootstrap is validated in this version.
#' @inheritParams SK.glm
#' @export
SK.geeglm <- function(x, which = NULL, sig.level = .05, round = 2, by = NULL,
                      vcov.method = c("robust", "naive", "vbeta", "vbeta.naiv",
                                      "vbeta.j1s", "vbeta.fij"),
                      engine = c("mvnorm", "chisq"), B = NULL, mc.control = list(),
                      averaging.scale = c("model", "response"),
                      inference.scale = c("model", "response"), analysis.scale = NULL,
                      display.scale = c("response", "model", "link"),
                      split.criterion = c("wald", "between"),
                      criterion = c("significance", "both", "effect_size"),
                      min.effect = 0, effect.scale = c("absolute", "relative"),
                      alpha.method = c("inherit", "spend"),
                      family.scope = c("node", "stratum", "analysis", "global"),
                      multiplicity = c("none", "bonferroni", "sidak"),
                      at = NULL, weights = "equal", emm.args = list(),
                      preflight = c("warn", "stop", "none"), preflight.args = list(),
                      seed = NULL, ...) {
  if (is.character(vcov.method)) vcov.method <- match.arg(vcov.method)
  if (length(engine) == 1L && identical(engine, "bootstrap"))
    stop("Constraint-based bootstrap is not available for geeglm: resampling whole ",
         "clusters alone does not impose the node null (equal EMMs) that split ",
         "calibration requires, and no null-centred cluster bootstrap is validated ",
         "in this version. Use engine='mvnorm' with a computed vcov.method ",
         "(for example 'robust').", call. = FALSE)
  emm.args$vcov.method <- vcov.method
  dots <- list(...); if (length(dots)) emm.args <- utils::modifyList(emm.args, dots)
  .sk_call_generalized(x, which, by, sig.level, round, match.arg(engine), B,
    mc.control, match.arg(averaging.scale), match.arg(inference.scale), analysis.scale,
    display.scale, match.arg(split.criterion), match.arg(criterion), min.effect,
    match.arg(effect.scale), match.arg(alpha.method), match.arg(family.scope),
    match.arg(multiplicity), target = "mean", at = at, weights = weights,
    emm.args = emm.args, preflight = match.arg(preflight), preflight.args = preflight.args,
    seed = seed, call = match.call())
}

#' Scott-KnottX for beta regression
#'
#' Partitions treatment levels using marginal means or other functionals exposed
#' by the `emmeans` adapter for `betareg` objects.
#'
#' @param x A fitted `betareg::betareg` model.
#' @param which Factor or interaction to partition.
#' @param sig.level Nominal significance level.
#' @param round Displayed decimal places.
#' @param by Conditioning factors.
#' @param target One of `"mean"`, `"precision"`, `"variance"`, `"quantile"`,
#'   or `"link"`. `"quantile"` is refused: `emmeans` returns no standard errors
#'   for betareg quantile EMMs, so no covariance matrix exists to calibrate
#'   the partition.
#' @param target.prob Quantile probability when `target = "quantile"`.
#' @param engine Inference engine; MVN calibration is the default. Constrained
#'   bootstrap is available only for `target = "link"`.
#' @param B Optional fixed Monte Carlo size.
#' @param mc.control List with `min.B`, `max.B`, `batch`, and `target.mcse`.
#' @param averaging.scale Scale for averaging predictions.
#' @param inference.scale Scale used by the split statistic.
#' @param analysis.scale Deprecated alias for `inference.scale`.
#' @param display.scale Scale for tables and figures.
#' @param split.criterion Criterion for split selection.
#' @param criterion Require significance, effect, or both.
#' @param min.effect Minimum practical effect.
#' @param effect.scale Absolute or relative effect scale.
#' @param alpha.method Alpha inheritance or spending.
#' @param family.scope Multiplicity family scope.
#' @param multiplicity No adjustment, Bonferroni, or Sidak.
#' @param at Reference-grid at specifications.
#' @param weights Marginal-averaging weights.
#' @param emm.args Additional arguments passed to `emmeans`.
#' @param preflight How to react to `SK_preflight()` findings.
#' @param preflight.args Additional arguments for `SK_preflight()`.
#' @param seed Optional reproducibility seed.
#' @export
SK.betareg <- function(x, which = NULL, sig.level = .05, round = 2, by = NULL,
                       target = c("mean", "precision", "variance", "quantile", "link"),
                       target.prob = 0.5,
                       engine = c("mvnorm", "bootstrap", "chisq"), B = NULL, mc.control = list(),
                       averaging.scale = c("model", "response"),
                       inference.scale = c("model", "response"), analysis.scale = NULL,
                       display.scale = c("response", "model", "link"),
                       split.criterion = c("wald", "between"),
                       criterion = c("significance", "both", "effect_size"),
                       min.effect = 0, effect.scale = c("absolute", "relative"),
                       alpha.method = c("inherit", "spend"),
                       family.scope = c("node", "stratum", "analysis", "global"),
                       multiplicity = c("none", "bonferroni", "sidak"),
                       at = NULL, weights = "equal", emm.args = list(),
                       preflight = c("warn", "stop", "none"), preflight.args = list(),
                       seed = NULL, ...) {
  target <- match.arg(target)
  if (target == "quantile")
    stop("target='quantile' is not available for betareg: emmeans returns no standard ",
         "errors (SE = NA) for betareg quantile EMMs, so no covariance matrix exists ",
         "to calibrate the partition. Use target='mean', 'precision', 'variance' or ",
         "'link' instead.", call. = FALSE)
  if (length(engine) == 1L && identical(engine, "bootstrap") && target != "link")
    stop("Constraint-based bootstrap for betareg is available only for target='link': ",
         "only the link-scale EMMs are linear in the mean coefficients, while the ",
         "mean/precision/variance/quantile targets use response-scale averaging. ",
         "Use engine='mvnorm' for those targets.", call. = FALSE)
  mode <- switch(target, mean = "response", precision = "precision",
                 variance = "variance", quantile = "quantile", link = "link")
  emm.args$mode <- mode
  if (target == "quantile") {
    if (!is.numeric(target.prob) || length(target.prob) != 1L || !is.finite(target.prob) || target.prob <= 0 || target.prob >= 1)
      stop("'target.prob' must be one probability strictly between 0 and 1.", call. = FALSE)
    emm.args$quantile <- target.prob
  }
  # response/variance/quantile modes are already response-scale/regridded by emmeans.
  if (target %in% c("mean", "variance", "quantile")) {
    averaging.scale <- "response"; inference.scale <- "response"; display.scale <- "response"
  }
  dots <- list(...); if (length(dots)) emm.args <- utils::modifyList(emm.args, dots)
  .sk_call_generalized(x, which, by, sig.level, round, match.arg(engine), B,
    mc.control, match.arg(averaging.scale), match.arg(inference.scale), analysis.scale,
    display.scale, match.arg(split.criterion), match.arg(criterion), min.effect,
    match.arg(effect.scale), match.arg(alpha.method), match.arg(family.scope),
    match.arg(multiplicity), target = target, target.prob = target.prob,
    at = at, weights = weights, emm.args = emm.args,
    preflight = match.arg(preflight), preflight.args = preflight.args,
    seed = seed, call = match.call())
}

.sk_ordinal_target <- function(x, target, category = NULL, cut = NULL, by = NULL,
                               at = NULL, emm.args = list()) {
  target <- match.arg(target, c("latent", "linear_predictor", "cumulative_probability",
                                "exceedance_probability", "probability", "mean_class", "scale"))
  mode <- switch(target,
    latent = "latent", linear_predictor = "linear.predictor",
    cumulative_probability = "cum.prob", exceedance_probability = "exc.prob",
    probability = "prob", mean_class = "mean.class", scale = "scale")
  emm.args$mode <- mode
  pseudo <- NULL
  selected <- NULL
  if (target == "probability") {
    pseudo <- .sk_response_name(x)
    if (is.null(pseudo)) stop("Unable to identify the ordinal response variable.", call. = FALSE)
    selected <- category
  } else if (target %in% c("linear_predictor", "cumulative_probability", "exceedance_probability")) {
    pseudo <- "cut"; selected <- cut
  }
  if (!is.null(pseudo)) {
    # Always route through the per-level grid (see .sk_ordinal_call()):
    # in emmeans prob/cum.prob modes the response pseudo-factor is not a
    # reference-grid factor, so `at = list(score = "5")` is silently
    # ignored and every treatment returns the same marginal probability
    # (1/nlevels) with a near-zero or NaN standard error.
    by <- unique(c(by, pseudo))
  }
  list(target = target, mode = mode, by = by, at = at, emm.args = emm.args,
       pseudo.factor = pseudo, selected = selected)
}

.sk_ordinal_call <- function(x, which, sig.level = .05, round = 2L, by = NULL,
                             target = "mean_class", category = NULL, cut = NULL,
                             engine = c("mvnorm", "chisq"), B = NULL, mc.control = list(),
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
                             at = NULL, weights = "equal", emm.args = list(),
                             preflight = c("warn", "stop", "none"),
                             preflight.args = list(),
                             seed = NULL, call = NULL, ...) {
  if (length(engine) == 1L && identical(engine, "bootstrap"))
    stop("Constraint-based bootstrap is not available for clm/clmm: the 'ordinal' ",
         "package provides no simulate() method for these objects, so responses ",
         "cannot be simulated from the restricted (null) model, and the ",
         "probability/mean-class targets are nonlinear functions of the ",
         "coefficients. Use engine='mvnorm'.", call. = FALSE)
  cfg <- .sk_ordinal_target(x, target, category, cut, by, at, emm.args)
  # emmeans implies re-gridding for latent/probability modes. The scale mode
  # in clm retains its log-scale transformation and must not be forced through
  # response-scale averaging here.
  if (!cfg$target %in% c("linear_predictor", "scale")) {
    averaging.scale <- "response"; inference.scale <- "response"; display.scale <- "response"
  }
  dots <- list(...); if (length(dots)) cfg$emm.args <- utils::modifyList(cfg$emm.args, dots)
  res <- .sk_call_generalized(x, which, cfg$by, sig.level, round, match.arg(engine), B,
    mc.control, averaging.scale, inference.scale, analysis.scale, display.scale,
    split.criterion, criterion, min.effect, effect.scale, alpha.method, family.scope,
    multiplicity, target = cfg$target, at = cfg$at, weights = weights,
    emm.args = cfg$emm.args, preflight = preflight, preflight.args = preflight.args,
    seed = seed, call = call)
  if (!is.null(cfg$selected)) res <- .sk_ordinal_select(res, cfg$pseudo.factor, cfg$selected)
  res
}

# Keep only the strata for one requested ordinal category/cut. When no other
# conditioning factor was given, the single remaining stratum is returned as
# one SK.generalized object; otherwise the filtered SK.by object is kept.
# Note the family budget: with family.scope "analysis"/"global" the alpha
# allocation was computed over all categories, so the selected analysis
# keeps that conservative budget.
.sk_ordinal_select <- function(res, pseudo, selected) {
  if (!inherits(res, "SK.by")) return(res)
  wanted <- as.character(selected)
  keep <- vapply(res$strata, function(s) {
    vals <- unique(as.character(s$table[[pseudo]]))
    length(vals) == 1L && identical(vals, wanted)
  }, logical(1))
  if (!any(keep))
    stop("Requested ", pseudo, " level '", selected,
         "' was not found in the ordinal analysis.", call. = FALSE)
  res$strata <- res$strata[keep]
  res$table <- do.call(rbind, lapply(res$strata, `[[`, "table"))
  if (length(res$strata) == 1L && length(res$by) == 1L) return(res$strata[[1L]])
  res
}

#' Scott-KnottX for cumulative link models
#'
#' Constrained bootstrap is not available for `clm`: the `ordinal` package
#' provides no `simulate()` method, so responses cannot be simulated from the
#' restricted (null) model.
#' @param x A fitted `ordinal::clm` model.
#' @param target Ordinal estimand: latent, linear predictor, cumulative/exceedance
#'   probability, class probability, mean class, or scale.
#' @param category Optional response category for `target = "probability"`; if
#'   omitted, one Scott-Knott partition is returned for each category.
#' @param cut Optional threshold for cumulative/exceedance/linear-predictor modes;
#'   if omitted, one partition is returned for each threshold.
#' @inheritParams SK.glm
#' @export
SK.clm <- function(x, which = NULL, sig.level = .05, round = 2, by = NULL,
                   target = c("latent", "probability", "exceedance_probability",
                              "cumulative_probability", "mean_class", "linear_predictor", "scale"),
                   category = NULL, cut = NULL,
                   engine = c("mvnorm", "chisq"), B = NULL, mc.control = list(),
                   averaging.scale = c("model", "response"),
                   inference.scale = c("model", "response"), analysis.scale = NULL,
                   display.scale = c("response", "model", "link"),
                   split.criterion = c("wald", "between"),
                   criterion = c("significance", "both", "effect_size"),
                   min.effect = 0, effect.scale = c("absolute", "relative"),
                   alpha.method = c("inherit", "spend"),
                   family.scope = c("node", "stratum", "analysis", "global"),
                   multiplicity = c("none", "bonferroni", "sidak"),
                   at = NULL, weights = "equal", emm.args = list(),
                   preflight = c("warn", "stop", "none"), preflight.args = list(),
                   seed = NULL, ...) {
  .sk_ordinal_call(x, which, sig.level, round, by, match.arg(target), category, cut,
    engine, B, mc.control, match.arg(averaging.scale), match.arg(inference.scale),
    analysis.scale, display.scale, match.arg(split.criterion), match.arg(criterion),
    min.effect, match.arg(effect.scale), match.arg(alpha.method), match.arg(family.scope),
    match.arg(multiplicity), at, weights, emm.args, match.arg(preflight), preflight.args,
    seed, match.call(), ...)
}

#' Scott-KnottX for cumulative link mixed models
#'
#' Constrained bootstrap is not available for `clmm`: the `ordinal` package
#' provides no `simulate()` method, so responses cannot be simulated from the
#' restricted (null) model.
#' @param x A fitted `ordinal::clmm` model.
#' @inheritParams SK.clm
#' @export
SK.clmm <- function(x, which = NULL, sig.level = .05, round = 2, by = NULL,
                    target = c("latent", "probability", "exceedance_probability",
                               "cumulative_probability", "mean_class", "linear_predictor"),
                    category = NULL, cut = NULL,
                    engine = c("mvnorm", "chisq"), B = NULL, mc.control = list(),
                    averaging.scale = c("model", "response"),
                    inference.scale = c("model", "response"), analysis.scale = NULL,
                    display.scale = c("response", "model", "link"),
                    split.criterion = c("wald", "between"),
                    criterion = c("significance", "both", "effect_size"),
                    min.effect = 0, effect.scale = c("absolute", "relative"),
                    alpha.method = c("inherit", "spend"),
                    family.scope = c("node", "stratum", "analysis", "global"),
                    multiplicity = c("none", "bonferroni", "sidak"),
                    at = NULL, weights = "equal", emm.args = list(),
                    preflight = c("warn", "stop", "none"), preflight.args = list(),
                    seed = NULL, ...) {
  .sk_ordinal_call(x, which, sig.level, round, by, match.arg(target), category, cut,
    engine, B, mc.control, match.arg(averaging.scale), match.arg(inference.scale),
    analysis.scale, display.scale, match.arg(split.criterion), match.arg(criterion),
    min.effect, match.arg(effect.scale), match.arg(alpha.method), match.arg(family.scope),
    match.arg(multiplicity), at, weights, emm.args, match.arg(preflight), preflight.args,
    seed, match.call(), ...)
}

#' Scott-KnottX for factor effects in generalized additive models
#'
#' Partitions only factor levels represented in a fitted `mgcv::gam`; smooth
#' functions are treated as adjustment terms. Clustering entire smooth curves is
#' deliberately outside this method's scope. Constrained bootstrap is available:
#' the EMM restrictions map to the full coefficient vector (including smooth
#' coefficients) and the smoothing parameters are re-estimated on every
#' bootstrap refit.
#'
#' @param x A fitted `mgcv::gam` model.
#' @param freq,use.unconditional Arguments controlling the covariance calculation
#'   used by `emmeans`/`mgcv`. `use.unconditional` corresponds to the
#'   `unconditional` argument in `mgcv::vcov.gam` support.
#' @param what Optional distributional component for supported `mgcv` families
#'   such as `gaulss`, `gevlss`, or `ziplss`.
#' @inheritParams SK.glm
#' @export
SK.gam <- function(x, which = NULL, sig.level = .05, round = 2, by = NULL,
                   freq = FALSE, use.unconditional = FALSE, what = NULL,
                   engine = c("mvnorm", "bootstrap", "chisq"), B = NULL, mc.control = list(),
                   averaging.scale = c("model", "response"),
                   inference.scale = c("model", "response"), analysis.scale = NULL,
                   display.scale = c("response", "model", "link"),
                   split.criterion = c("wald", "between"),
                   criterion = c("significance", "both", "effect_size"),
                   min.effect = 0, effect.scale = c("absolute", "relative"),
                   alpha.method = c("inherit", "spend"),
                   family.scope = c("node", "stratum", "analysis", "global"),
                   multiplicity = c("none", "bonferroni", "sidak"),
                   at = NULL, weights = "equal", emm.args = list(),
                   preflight = c("warn", "stop", "none"), preflight.args = list(),
                   seed = NULL, ...) {
  if (is.null(which)) stop("For GAMs, 'which' must explicitly identify factor effect(s) to partition.", call. = FALSE)
  .sk_factor_only_gam(x, which)
  emm.args$freq <- isTRUE(freq)
  emm.args$unconditional <- isTRUE(use.unconditional)
  dots <- list(...); if (length(dots)) emm.args <- utils::modifyList(emm.args, dots)
  .sk_call_generalized(x, which, by, sig.level, round, match.arg(engine), B,
    mc.control, match.arg(averaging.scale), match.arg(inference.scale), analysis.scale,
    display.scale, match.arg(split.criterion), match.arg(criterion), min.effect,
    match.arg(effect.scale), match.arg(alpha.method), match.arg(family.scope),
    match.arg(multiplicity), what = what, target = "factor_emm",
    at = at, weights = weights, emm.args = emm.args,
    preflight = match.arg(preflight), preflight.args = preflight.args,
    seed = seed, call = match.call())
}
