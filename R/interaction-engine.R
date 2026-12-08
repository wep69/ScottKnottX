# Advanced interaction decomposition with family-wide multiplicity -------------

.sk_analysis_family_size <- function(model, which, by = NULL, component = NULL,
                                     what = NULL, averaging.scale = "model",
                                     at = NULL, weights = "equal", emm.args = list()) {
  e <- tryCatch(.sk_emmeans_base(model, which = which, by = by, component = component,
                                 what = what, at = at, weights = weights,
                                 emm.args = emm.args, averaging.scale = averaging.scale),
                error = function(e) NULL)
  if (is.null(e)) return(NA_real_)
  s <- tryCatch(as.data.frame(summary(e)), error = function(e) NULL)
  if (is.null(s)) return(NA_real_)
  if (is.null(by) || !length(by)) return(.sk_family_nodes(nrow(s)))
  key <- apply(s[, by, drop = FALSE], 1L, paste, collapse = " | ")
  sum(vapply(split(seq_len(nrow(s)), key), function(ii) .sk_family_nodes(length(ii)), numeric(1)))
}

SK_interaction <- function(model, specs, simple = "each", sig.level = .05,
                           round = 2, engine = c("mvnorm", "bootstrap", "chisq"),
                           B = NULL, mc.control = list(),
                           averaging.scale = c("model", "response"),
                           inference.scale = c("model", "response"), analysis.scale = NULL,
                           display.scale = c("response", "model", "link"),
                           split.criterion = c("wald", "between"),
                           criterion = c("significance", "both", "effect_size"),
                           min.effect = 0, effect.scale = c("absolute", "relative"),
                           alpha.method = c("inherit", "spend"),
                           family.scope = c("node", "stratum", "analysis", "global"),
                           multiplicity = c("none", "bonferroni", "sidak"),
                           component = NULL, what = NULL,
                           target = c("parameter", "mean", "median", "quantile", "variance", "exceedance",
                                      "precision", "latent", "linear_predictor", "cumulative_probability",
                                      "exceedance_probability", "probability", "mean_class", "factor_emm"),
                           target.prob = 0.5, threshold = NULL, category = NULL, cut = NULL,
                           vcov.method = "robust", freq = FALSE, use.unconditional = FALSE,
                           functional.quadrature = 2048L,
                           df.method = c("auto", "kenward-roger", "satterthwaite", "asymptotic"),
                           preflight = c("warn", "stop", "none"), preflight.args = list(),
                           at = NULL, weights = "equal", emm.args = list(),
                           seed = NULL, ...) {
  info <- .sk_parse_specs(specs); items <- .sk_simple_items(simple, info$primary)
  dots <- list(...); if (length(dots)) emm.args <- utils::modifyList(emm.args, dots)
  engine <- match.arg(engine); averaging.scale <- match.arg(averaging.scale)
  inference.scale <- match.arg(inference.scale); display.scale0 <- display.scale
  split.criterion <- match.arg(split.criterion); criterion <- match.arg(criterion)
  effect.scale <- match.arg(effect.scale); alpha.method <- match.arg(alpha.method)
  family.scope <- match.arg(family.scope); multiplicity <- match.arg(multiplicity)
  target <- match.arg(target); df.method <- match.arg(df.method); preflight <- match.arg(preflight)

  ordinal.pseudo <- NULL
  ordinal.selected <- NULL
  if (inherits(model, "geeglm")) {
    if (!target %in% c("parameter", "mean")) stop("GEE interaction analyses currently use target='mean'.", call. = FALSE)
    target <- "mean"
    emm.args$vcov.method <- vcov.method
  }
  if (inherits(model, "betareg")) {
    if (target == "parameter") target <- "mean"
    if (!target %in% c("mean", "precision", "variance", "quantile"))
      stop("For betareg interaction analyses use target='mean', 'precision', 'variance', or 'quantile'.", call. = FALSE)
    emm.args$mode <- switch(target, mean = "response", precision = "precision", variance = "variance", quantile = "quantile")
    if (target == "quantile") emm.args$quantile <- target.prob
    if (target %in% c("mean", "variance", "quantile")) { averaging.scale <- "response"; inference.scale <- "response"; display.scale0 <- "response" }
  }
  if (inherits(model, c("clm", "clmm"))) {
    if (target == "parameter") target <- "latent"
    allowed.ordinal <- c("latent", "linear_predictor", "cumulative_probability", "exceedance_probability", "probability", "mean_class")
    if (inherits(model, "clm")) allowed.ordinal <- c(allowed.ordinal, "scale")
    if (!target %in% allowed.ordinal) stop("Unsupported ordinal target for this model class.", call. = FALSE)
    cfg <- .sk_ordinal_target(model, target, category = category, cut = cut, by = NULL, at = at, emm.args = emm.args)
    emm.args <- cfg$emm.args; at <- cfg$at; ordinal.pseudo <- cfg$pseudo.factor; ordinal.selected <- cfg$selected
    if (!target %in% c("linear_predictor", "scale")) { averaging.scale <- "response"; inference.scale <- "response"; display.scale0 <- "response" }
  }
  if (inherits(model, "gam")) {
    if (!target %in% c("parameter", "factor_emm")) stop("GAM interaction analyses currently partition factor EMMs only.", call. = FALSE)
    target <- "factor_emm"
    for (ii in seq_along(items)) .sk_factor_only_gam(model, paste(items[[ii]], collapse = ":"))
    emm.args$freq <- isTRUE(freq); emm.args$unconditional <- isTRUE(use.unconditional)
  }

  analyses.spec <- vector("list", length(items)); nm <- character(length(items))
  for (i in seq_along(items)) {
    svars <- items[[i]]; by.vars <- unique(c(info$by, setdiff(info$primary, svars)))
    # The ordinal pseudo-factor is always part of the conditioning grid;
    # a single requested category/cut is selected afterwards (see
    # .sk_ordinal_select()), because `at` cannot select it in emmeans.
    if (!is.null(ordinal.pseudo)) by.vars <- unique(c(by.vars, ordinal.pseudo))
    analyses.spec[[i]] <- list(which = paste(svars, collapse = ":"),
                               by = if (length(by.vars)) by.vars else NULL,
                               simple = svars)
    nm[i] <- .sk_interaction_name(svars, by.vars)
  }
  names(analyses.spec) <- make.unique(nm)

  global.size <- NULL
  if (family.scope == "global" && multiplicity != "none") {
    sizes <- vapply(analyses.spec, function(z) {
      .sk_analysis_family_size(model, z$which, z$by, component = component,
                               what = if (inherits(model, "gam")) what else if (target == "parameter") what else if (inherits(model, "gamlss")) "mu" else NULL,
                               averaging.scale = averaging.scale, at = at,
                               weights = weights, emm.args = emm.args)
    }, numeric(1))
    if (any(!is.finite(sizes)))
      stop("Unable to determine the global multiplicity family size for all requested simple-effect analyses.")
    global.size <- sum(sizes)
  }

  analyses <- vector("list", length(analyses.spec)); names(analyses) <- names(analyses.spec)
  for (i in seq_along(analyses.spec)) {
    z <- analyses.spec[[i]]
    analyses[[i]] <- .sk_generalized_model(
      model, which = z$which, by = z$by, sig.level = sig.level, round = round,
      engine = engine, B = B, mc.control = mc.control,
      averaging.scale = averaging.scale, inference.scale = inference.scale,
      analysis.scale = analysis.scale, display.scale = display.scale0,
      split.criterion = split.criterion, criterion = criterion,
      min.effect = min.effect, effect.scale = effect.scale,
      alpha.method = alpha.method, family.scope = family.scope,
      multiplicity = multiplicity, family.size.override = global.size,
      component = component, what = if (inherits(model, "gam")) what else if (target == "parameter") what else NULL,
      target = target, target.prob = target.prob, threshold = threshold,
      functional.quadrature = functional.quadrature, df.method = df.method,
      preflight = preflight, preflight.args = preflight.args,
      at = at, weights = weights, emm.args = emm.args,
      seed = if (is.null(seed)) NULL else seed + i - 1L, call = match.call()
    )
    if (!is.null(ordinal.selected))
      analyses[[i]] <- .sk_ordinal_select(analyses[[i]], ordinal.pseudo, ordinal.selected)
  }

  structure(list(analyses = analyses, specs = specs, primary = info$primary,
                 explicit.by = info$by, simple = simple, model = model,
                 engine = engine, sig.level = sig.level,
                 averaging.scale = averaging.scale, inference.scale = inference.scale,
                 family.scope = family.scope, multiplicity = multiplicity,
                 global.family.size = global.size, target = target,
                 call = match.call()), class = c("SK.list", "list"))
}

print.SK.list <- function(x, digits = 4L, ...) {
  cat("ScottKnottX interaction decomposition\n")
  cat("Grid:", paste(x$primary, collapse = " * "))
  if (length(x$explicit.by)) cat(" | ", paste(x$explicit.by, collapse = " * "), sep = "")
  cat("\nEngine:", x$engine, " | nominal alpha:", x$sig.level,
      " | multiplicity:", x$multiplicity, " | scope:", x$family.scope, "\n")
  if (!is.null(x$global.family.size)) cat("Global candidate-node family size:", x$global.family.size, "\n")
  cat("\n")
  for (nm in names(x$analyses)) {
    cat("========== ", nm, " ==========\n", sep = "")
    z <- x$analyses[[nm]]
    if (inherits(z, "SK.by")) print.SK.by(z, digits = digits, ...)
    else print.SK.generalized(z, digits = digits, ...)
    cat("\n")
  }
  invisible(x)
}
