# Public generalized S3 adapters with advanced controls ------------------------

.sk_call_generalized <- function(x, which, by, sig.level, round, engine, B,
                                 mc.control, averaging.scale, inference.scale,
                                 analysis.scale, display.scale, split.criterion,
                                 criterion, min.effect, effect.scale, alpha.method,
                                 family.scope, multiplicity, component = NULL,
                                 what = NULL, target = "parameter", target.prob = 0.5,
                                 threshold = NULL, functional.quadrature = 2048L,
                                 df.method = "auto", preflight = "warn",
                                 preflight.args = list(), at = NULL,
                                 weights = "equal", emm.args = list(), seed = NULL,
                                 call = NULL) {
  .sk_generalized_model(
    x, which = which, by = by, sig.level = sig.level, round = round,
    engine = engine, B = B, mc.control = mc.control,
    averaging.scale = averaging.scale, inference.scale = inference.scale,
    analysis.scale = analysis.scale, display.scale = display.scale,
    split.criterion = split.criterion, criterion = criterion,
    min.effect = min.effect, effect.scale = effect.scale,
    alpha.method = alpha.method, family.scope = family.scope,
    multiplicity = multiplicity, component = component, what = what,
    target = target, target.prob = target.prob, threshold = threshold,
    functional.quadrature = functional.quadrature, df.method = df.method,
    preflight = preflight, preflight.args = preflight.args,
    at = at, weights = weights, emm.args = emm.args, seed = seed, call = call
  )
}

#' Scott-KnottX for generalized linear models
#'
#' @param x A fitted model object.
#' @param which Factor or interaction to partition.
#' @param fl1,fl2,error Legacy ANOVA arguments; use `by` for generalized models.
#' @param sig.level Nominal significance level.
#' @param round Displayed decimal places.
#' @param by Conditioning factors.
#' @param engine Inference engine.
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
#' @param ... Additional method arguments.
#' @export
SK.glm <- function(x, which = NULL, fl1 = NULL, fl2 = NULL, error = NULL,
                   sig.level = .05, round = 2, by = NULL,
                   engine = c("mvnorm", "bootstrap", "chisq"), B = NULL,
                   mc.control = list(), averaging.scale = c("model", "response"),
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
  if (!is.null(fl1) || !is.null(fl2) || !is.null(error))
    stop("For generalized models use 'by'; fl1/fl2/error are legacy-ANOVA arguments.")
  dots <- list(...); if (length(dots)) emm.args <- utils::modifyList(emm.args, dots)
  .sk_call_generalized(x, which, by, sig.level, round, match.arg(engine), B,
    mc.control, match.arg(averaging.scale), match.arg(inference.scale), analysis.scale,
    display.scale, match.arg(split.criterion), match.arg(criterion), min.effect,
    match.arg(effect.scale), match.arg(alpha.method), match.arg(family.scope),
    match.arg(multiplicity), at = at, weights = weights, emm.args = emm.args,
    preflight = match.arg(preflight), preflight.args = preflight.args,
    seed = seed, call = match.call())
}

SK.negbin <- function(x, ...) {
  res <- SK.glm(x, ...)
  if (inherits(res, "SK.by")) class(res) <- c("SK.negbin.by", class(res))
  else class(res) <- c("SK.negbin", class(res))
  res
}

SK.glmerMod <- function(x, which = NULL, fl1 = NULL, fl2 = NULL, error = NULL,
                        sig.level = .05, round = 2, by = NULL,
                        engine = c("mvnorm", "bootstrap", "chisq"), B = NULL,
                        mc.control = list(), averaging.scale = c("model", "response"),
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
  if (!is.null(fl1) || !is.null(fl2) || !is.null(error))
    stop("For GLMMs use 'by' rather than legacy fl1/fl2/error arguments.")
  dots <- list(...); if (length(dots)) emm.args <- utils::modifyList(emm.args, dots)
  .sk_call_generalized(x, which, by, sig.level, round, match.arg(engine), B,
    mc.control, match.arg(averaging.scale), match.arg(inference.scale), analysis.scale,
    display.scale, match.arg(split.criterion), match.arg(criterion), min.effect,
    match.arg(effect.scale), match.arg(alpha.method), match.arg(family.scope),
    match.arg(multiplicity), at = at, weights = weights, emm.args = emm.args,
    preflight = match.arg(preflight), preflight.args = preflight.args,
    seed = seed, call = match.call())
}

SK.glmmTMB <- function(x, which = NULL, sig.level = .05, round = 2, by = NULL,
                       component = c("cond", "zi", "disp", "response", "cmean"),
                       engine = c("mvnorm", "chisq"), B = NULL,
                       mc.control = list(), averaging.scale = c("model", "response"),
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
  component <- match.arg(component)
  if (length(engine) == 1L && identical(engine, "bootstrap"))
    stop("Constraint-based bootstrap is not available for glmmTMB component '",
         component, "': the emmeans linear-function matrix has no stable map to the ",
         "model coefficients (the cond, zi and disp linfcts share bare coefficient ",
         "names, so a linfct cannot be attributed to one component, and the ",
         "response/cmean linfcts are identity regrids of a nonlinear function of ",
         "the cond and zi coefficients), and glmmTMB::simulate() always simulates ",
         "from the fitted parameters (it has no way to take restricted values). ",
         "Use engine='mvnorm'.", call. = FALSE)
  engine <- match.arg(engine)
  dots <- list(...); if (length(dots)) emm.args <- utils::modifyList(emm.args, dots)
  .sk_call_generalized(x, which, by, sig.level, round, engine, B,
    mc.control, match.arg(averaging.scale), match.arg(inference.scale), analysis.scale,
    display.scale, match.arg(split.criterion), match.arg(criterion), min.effect,
    match.arg(effect.scale), match.arg(alpha.method), match.arg(family.scope),
    match.arg(multiplicity), component = component, at = at, weights = weights,
    emm.args = emm.args, preflight = match.arg(preflight),
    preflight.args = preflight.args, seed = seed, call = match.call())
}

SK.gamlss <- function(x, which = NULL, sig.level = .05, round = 2, by = NULL,
                      what = c("mu", "sigma", "nu", "tau"),
                      target = c("parameter", "mean", "median", "quantile", "variance", "exceedance"),
                      target.prob = 0.5, threshold = NULL,
                      functional.quadrature = 2048L,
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
  what <- match.arg(what); target <- match.arg(target)
  if (length(engine) == 1L && identical(engine, "bootstrap"))
    stop("Constraint-based bootstrap is not available for GAMLSS: derived functionals ",
         "use the block-diagonal covariance approximation with the mvnorm/chisq engines, ",
         "and no constrained simulation is available for GAMLSS parameter grids. ",
         "Use engine='mvnorm'.", call. = FALSE)
  dots <- list(...); if (length(dots)) emm.args <- utils::modifyList(emm.args, dots)
  .sk_call_generalized(x, which, by, sig.level, round, match.arg(engine), B,
    mc.control, match.arg(averaging.scale), match.arg(inference.scale), analysis.scale,
    display.scale, match.arg(split.criterion), match.arg(criterion), min.effect,
    match.arg(effect.scale), match.arg(alpha.method), match.arg(family.scope),
    match.arg(multiplicity), what = if (target == "parameter") what else NULL,
    target = target, target.prob = target.prob, threshold = threshold,
    functional.quadrature = functional.quadrature, at = at, weights = weights,
    emm.args = emm.args, preflight = match.arg(preflight),
    preflight.args = preflight.args, seed = seed, call = match.call())
}

SK.lm <- function(x, which = NULL, fl1 = NULL, fl2 = NULL, error = NULL,
                  sig.level = .05, round = 2, by = NULL,
                  engine = c("legacy", "mvnorm", "bootstrap", "chisq"), B = NULL,
                  mc.control = list(), averaging.scale = c("model", "response"),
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
  if (inherits(x, "glm")) {
    eng <- match.arg(engine); if (eng == "legacy") eng <- "mvnorm"
    return(SK.glm(x, which = which, fl1 = fl1, fl2 = fl2, error = error,
      sig.level = sig.level, round = round, by = by, engine = eng, B = B,
      mc.control = mc.control, averaging.scale = averaging.scale,
      inference.scale = inference.scale, analysis.scale = analysis.scale,
      display.scale = display.scale, split.criterion = split.criterion,
      criterion = criterion, min.effect = min.effect, effect.scale = effect.scale,
      alpha.method = alpha.method, family.scope = family.scope,
      multiplicity = multiplicity, at = at, weights = weights, emm.args = emm.args,
      preflight = preflight, preflight.args = preflight.args, seed = seed, ...))
  }
  engine <- match.arg(engine)
  if (engine == "legacy") {
    if (!is.null(by)) stop("'by' is available with generalized engines, not engine='legacy'.")
    return(.sk_legacy_lm(x = x, which = which, fl1 = fl1, fl2 = fl2, error = error,
                        sig.level = sig.level, round = round, ...))
  }
  if (!is.null(fl1) || !is.null(fl2) || !is.null(error))
    stop("Generalized lm inference uses 'by'; fl1/fl2/error are legacy-only.")
  dots <- list(...); if (length(dots)) emm.args <- utils::modifyList(emm.args, dots)
  .sk_call_generalized(x, which, by, sig.level, round, engine, B, mc.control,
    match.arg(averaging.scale), match.arg(inference.scale), analysis.scale,
    display.scale, match.arg(split.criterion), match.arg(criterion), min.effect,
    match.arg(effect.scale), match.arg(alpha.method), match.arg(family.scope),
    match.arg(multiplicity), at = at, weights = weights, emm.args = emm.args,
    preflight = match.arg(preflight), preflight.args = preflight.args,
    seed = seed, call = match.call())
}

SK.lmerMod <- function(x, which = NULL, fl1 = NULL, fl2 = NULL, error = NULL,
                       sig.level = .05, round = 2, by = NULL,
                       engine = c("legacy", "mvnorm", "bootstrap", "chisq"), B = NULL,
                       mc.control = list(), averaging.scale = c("model", "response"),
                       inference.scale = c("model", "response"), analysis.scale = NULL,
                       display.scale = c("response", "model", "link"),
                       df.method = c("auto", "kenward-roger", "satterthwaite", "asymptotic"),
                       split.criterion = c("wald", "between"),
                       criterion = c("significance", "both", "effect_size"),
                       min.effect = 0, effect.scale = c("absolute", "relative"),
                       alpha.method = c("inherit", "spend"),
                       family.scope = c("node", "stratum", "analysis", "global"),
                       multiplicity = c("none", "bonferroni", "sidak"),
                       at = NULL, weights = "equal", emm.args = list(),
                       preflight = c("warn", "stop", "none"), preflight.args = list(),
                       seed = NULL, ...) {
  engine <- match.arg(engine)
  if (engine == "legacy") {
    if (!is.null(by)) stop("'by' is available with generalized engines, not engine='legacy'.")
    return(.sk_legacy_lmerMod(x = x, which = which, fl1 = fl1, fl2 = fl2,
                             error = error, sig.level = sig.level, round = round, ...))
  }
  if (!is.null(fl1) || !is.null(fl2) || !is.null(error))
    stop("Generalized lmer inference uses 'by'; fl1/fl2/error are legacy-only.")
  dots <- list(...); if (length(dots)) emm.args <- utils::modifyList(emm.args, dots)
  .sk_call_generalized(x, which, by, sig.level, round, engine, B, mc.control,
    match.arg(averaging.scale), match.arg(inference.scale), analysis.scale,
    display.scale, match.arg(split.criterion), match.arg(criterion), min.effect,
    match.arg(effect.scale), match.arg(alpha.method), match.arg(family.scope),
    match.arg(multiplicity), df.method = match.arg(df.method), at = at,
    weights = weights, emm.args = emm.args, preflight = match.arg(preflight),
    preflight.args = preflight.args, seed = seed, call = match.call())
}

SK.formula <- function(formula, data = NULL, which = NULL, fl1 = NULL, fl2 = NULL,
                       error = NULL, sig.level = .05, round = 2, family = NULL,
                       by = NULL, engine = c("legacy", "mvnorm", "bootstrap", "chisq"),
                       model.args = list(), ...) {
  engine <- match.arg(engine)
  if (is.null(family) && engine == "legacy")
    return(.sk_legacy_formula(formula = formula, data = data, which = which,
      fl1 = fl1, fl2 = fl2, error = error, sig.level = sig.level, round = round, ...))
  if (grepl("Error\\s*\\(", paste(deparse(formula), collapse = "")))
    stop("Formula models containing Error() are supported only by engine='legacy'.")
  fitargs <- c(list(formula = formula, data = data), model.args)
  if (is.null(family)) fit <- do.call(stats::lm, fitargs)
  else { fitargs$family <- family; fit <- do.call(stats::glm, fitargs); if (engine == "legacy") engine <- "mvnorm" }
  res <- SK(fit, which = which, fl1 = fl1, fl2 = fl2, error = error,
            sig.level = sig.level, round = round, by = by, engine = engine, ...)
  res$call <- match.call(); if (!inherits(res, "SK.by")) class(res) <- unique(c("SK.formula", class(res)))
  res
}

print.SK.generalized <- function(x, digits = 4L, ...) {
  cat("ScottKnottX covariance-aware partitioning\n")
  cat("Engine:", x$engine,
      " | averaging:", x$estimand$averaging.scale,
      " | inference:", x$estimand$inference.scale,
      " | display:", x$estimand$display.scale, "\n")
  cat("Multiplicity:", x$multiplicity, " | scope:", x$family.scope,
      " | family size:", x$family.size, "\n")
  if (!is.null(x$component)) cat("glmmTMB component:", x$component, "\n")
  if (!is.null(x$what)) cat("GAMLSS parameter:", x$what, "\n")
  if (!is.null(x$target) && x$target != "parameter") cat("GAMLSS target:", x$target, "\n")
  if (!is.null(x$estimand$covariance.approximation))
    cat("Covariance approximation:", x$estimand$covariance.approximation, "\n")
  if (!is.null(x$preflight)) cat("Pre-flight:", toupper(x$preflight$status), "\n")
  cat("Nominal alpha:", x$out$Sig.level, " | effective alpha:", x$out$Effective.alpha, "\n\n")
  print(x$table, digits = digits, ...)
  cat("\nPartition decisions\n"); print(x$stat, digits = digits, ...)
  invisible(x)
}

summary.SK.generalized <- function(object, ...) { print.SK.generalized(object, ...); invisible(object) }
